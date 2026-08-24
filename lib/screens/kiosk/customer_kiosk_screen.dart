import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/product_model.dart';
import '../../models/store_model.dart';
import '../../models/draft_order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/company_store_provider.dart';
import '../../providers/draft_order_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/transaction_provider.dart';
import '../pos/widgets/payment_modal.dart';
import '../pos/widgets/payment_success_dialog.dart';
import '../auth/login_screen.dart';

class CustomerKioskScreen extends StatefulWidget {
  const CustomerKioskScreen({super.key});

  @override
  State<CustomerKioskScreen> createState() => _CustomerKioskScreenState();
}

class _CustomerKioskScreenState extends State<CustomerKioskScreen> {
  final Map<int, int> _cart = {}; // productId -> quantity
  final Map<int, ProductModel> _cartProducts = {};
  String _searchQuery = '';
  int? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      context.read<CategoryProvider>().loadCategories();
      context.read<CompanyStoreProvider>().loadCompaniesAndStores().then((_) {
        final stores = context.read<CompanyStoreProvider>().stores;
        if (auth.currentStore == null && stores.isNotEmpty) {
          auth.selectStore(stores.first);
        }
        final activeStoreId = auth.currentStore?.id ?? (stores.isNotEmpty ? stores.first.id : 1);
        context.read<ProductProvider>().loadProducts(storeId: activeStoreId);
      });
    });
  }

  int get _totalItems => _cart.values.fold(0, (sum, q) => sum + q);

  double get _totalPrice {
    double total = 0;
    _cart.forEach((id, qty) {
      final p = _cartProducts[id];
      if (p != null) total += (p.sellPrice * qty);
    });
    return total;
  }

  void _addItem(ProductModel p) {
    setState(() {
      final current = _cart[p.id!] ?? 0;
      if (current < p.stock) {
        _cart[p.id!] = current + 1;
        _cartProducts[p.id!] = p;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Stok ${p.name} hanya tersisa ${p.stock}!'), backgroundColor: Colors.orange),
        );
      }
    });
  }

  void _removeItem(ProductModel p) {
    setState(() {
      final current = _cart[p.id!] ?? 0;
      if (current > 1) {
        _cart[p.id!] = current - 1;
      } else {
        _cart.remove(p.id!);
        _cartProducts.remove(p.id!);
      }
    });
  }

  void _handleLogout() {
    final auth = context.read<AuthProvider>();
    auth.logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _directSelfPayment() async {
    if (_cart.isEmpty) return;

    final storeId = context.read<AuthProvider>().currentStore?.id ?? 1;
    final grandTotal = _totalPrice;
    final result = await showDialog<PaymentModalResult>(
      context: context,
      builder: (_) => PaymentModal(grandTotal: grandTotal, allowCash: false),
    );

    if (result != null && mounted) {
      final cartProvider = context.read<CartProvider>();
      cartProvider.clearCart();

      _cart.forEach((id, qty) {
        final p = _cartProducts[id];
        if (p != null) {
          cartProvider.addToCart(p, qty: qty);
        }
      });

      cartProvider.setPaymentMethod(result.paymentMethod);
      cartProvider.setPayAmount(result.payAmount);

      final txnProvider = context.read<TransactionProvider>();
      final productProvider = context.read<ProductProvider>();
      final txn = await txnProvider.processCheckout(
        cartProvider,
        cashierName: 'Pembeli Self-Service',
        storeId: storeId,
        productProvider: productProvider,
      );

      if (txn != null && mounted) {
        setState(() {
          _cart.clear();
          _cartProducts.clear();
        });

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => PaymentSuccessDialog(transaction: txn),
        );
      }
    }
  }

  void _submitDraftOrder() async {
    if (_cart.isEmpty) return;

    final storeId = context.read<AuthProvider>().currentStore?.id ?? 1;
    final items = <DraftOrderItemModel>[];
    _cart.forEach((id, qty) {
      final p = _cartProducts[id];
      if (p != null) {
        items.add(DraftOrderItemModel(
          productId: p.id!,
          productName: p.name,
          sellPrice: p.sellPrice,
          quantity: qty,
          subtotal: p.sellPrice * qty,
        ));
      }
    });

    final draftOrder = await context.read<DraftOrderProvider>().submitCustomerOrder(
      storeId: storeId,
      items: items,
      totalAmount: _totalPrice,
    );

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Column(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.green, size: 60),
            SizedBox(height: 8),
            Text('Pesanan Terkirim ke Kasir!', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Tunjukkan Nomor Antrean ini ke Kasir saat melakukan pembayaran:'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary),
              ),
              child: Text(
                draftOrder.orderNumber,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary, letterSpacing: 1.5),
              ),
            ),
            const SizedBox(height: 12),
            Text('Total: ${CurrencyFormatter.format(_totalPrice)} ($_totalItems Item)', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            onPressed: () {
              setState(() {
                _cart.clear();
                _cartProducts.clear();
              });
              Navigator.pop(ctx);
            },
            child: const Text('PESAN LAGI'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final categoryProvider = context.watch<CategoryProvider>();
    final authProvider = context.watch<AuthProvider>();
    final companyStoreProvider = context.watch<CompanyStoreProvider>();
    final storeName = authProvider.currentStore?.name ?? 'QuickPOS Store';

    final filteredProducts = productProvider.products.where((p) {
      final matchQuery = p.name.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchCategory = _selectedCategoryId == null || p.categoryId == _selectedCategoryId;
      return matchQuery && matchCategory;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.qr_code_2, color: AppColors.primary),
                SizedBox(width: 8),
                Text('E-Menu Self Service', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
            Text('Selamat Datang di $storeName', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
            tooltip: 'Logout Akun Pembeli',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Logout Akun'),
                  content: const Text('Apakah Anda yakin ingin keluar dari akun Pembeli?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Batal'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _handleLogout();
                      },
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Store Selector Banner for Customer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: AppColors.primary.withValues(alpha: 0.08),
                child: Row(
                  children: [
                    const Icon(Icons.storefront_rounded, color: AppColors.primary, size: 22),
                    const SizedBox(width: 8),
                    const Text('Pilih Toko:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: authProvider.currentStore?.id ?? (companyStoreProvider.stores.isNotEmpty ? companyStoreProvider.stores.first.id : null),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: companyStoreProvider.stores.map((store) {
                          return DropdownMenuItem<int>(
                            value: store.id,
                            child: Text(
                              store.name,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (newStoreId) {
                          if (newStoreId != null) {
                            final selectedStore = companyStoreProvider.stores.firstWhere((s) => s.id == newStoreId);
                            setState(() {
                              _cart.clear();
                              _cartProducts.clear();
                            });
                            authProvider.selectStore(selectedStore);
                            productProvider.loadProducts(storeId: newStoreId);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Search & Category Bar
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Cari menu favorit Anda...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          FilterChip(
                            label: const Text('Semua'),
                            selected: _selectedCategoryId == null,
                            onSelected: (_) => setState(() => _selectedCategoryId = null),
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(color: _selectedCategoryId == null ? Colors.white : null),
                          ),
                          const SizedBox(width: 8),
                          ...categoryProvider.categories.map(
                            (cat) => Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: FilterChip(
                                label: Text(cat.name),
                                selected: _selectedCategoryId == cat.id,
                                onSelected: (_) => setState(() => _selectedCategoryId = cat.id),
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(color: _selectedCategoryId == cat.id ? Colors.white : null),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Product Visual Menu Grid for Customers
              Expanded(
                child: filteredProducts.isEmpty
                    ? const Center(child: Text('Menu tidak ditemukan.'))
                    : GridView.builder(
                        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 100),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.82,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: filteredProducts.length,
                        itemBuilder: (context, index) {
                          final p = filteredProducts[index];
                          final qtyInCart = _cart[p.id] ?? 0;

                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 2,
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: p.imageUrl != null && p.imageUrl!.isNotEmpty
                                          ? CachedNetworkImage(
                                              imageUrl: p.imageUrl!,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                              placeholder: (ctx, url) => Container(color: Colors.grey.shade200),
                                              errorWidget: (ctx, url, err) => const Icon(Icons.fastfood, size: 40),
                                            )
                                          : Container(color: AppColors.primary.withValues(alpha: 0.1), child: const Center(child: Icon(Icons.fastfood, size: 40, color: AppColors.primary))),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 2),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        CurrencyFormatter.format(p.sellPrice),
                                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: p.stock <= 0
                                              ? Colors.red.withValues(alpha: 0.15)
                                              : (p.isLowStock
                                                  ? Colors.orange.withValues(alpha: 0.15)
                                                  : Colors.green.withValues(alpha: 0.15)),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          p.stock <= 0 ? 'HABIS' : '${p.stock} ${p.unit}',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: p.stock <= 0
                                                ? Colors.red
                                                : (p.isLowStock ? Colors.orange.shade800 : Colors.green.shade800),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),

                                  // Add to Cart Buttons
                                  p.stock <= 0
                                      ? SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.grey.shade400,
                                              foregroundColor: Colors.white,
                                            ),
                                            onPressed: null,
                                            icon: const Icon(Icons.remove_shopping_cart, size: 16),
                                            label: const Text('HABIS', style: TextStyle(fontWeight: FontWeight.bold)),
                                          ),
                                        )
                                      : (qtyInCart == 0
                                          ? SizedBox(
                                              width: double.infinity,
                                              child: ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                                                onPressed: () => _addItem(p),
                                                icon: const Icon(Icons.add_shopping_cart, size: 16),
                                                label: const Text('PILIH'),
                                              ),
                                            )
                                          : Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red), onPressed: () => _removeItem(p)),
                                                Text('$qtyInCart', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                                IconButton(icon: const Icon(Icons.add_circle, color: Colors.green), onPressed: () => _addItem(p)),
                                              ],
                                            )),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),

          // Bottom Floating Customer Cart Bar
          if (_cart.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 10)],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$_totalItems Menu Dipilih', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                        Text(CurrencyFormatter.format(_totalPrice), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                          onPressed: _directSelfPayment,
                          icon: const Icon(Icons.payment_rounded, size: 16),
                          label: const Text('BAYAR MANDIRI', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                          onPressed: _submitDraftOrder,
                          child: const Text('KE KASIR', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
