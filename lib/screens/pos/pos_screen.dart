import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/draft_order_provider.dart';
import '../products/add_edit_product_screen.dart';
import '../cart/cart_screen.dart';
import 'barcode_scanner_screen.dart';
import 'widgets/cart_bottom_sheet.dart';
import 'widgets/product_card.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final storeId = auth.currentStore?.id;
      context.read<CategoryProvider>().loadCategories();
      context.read<ProductProvider>().loadProducts(storeId: storeId);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showPendingDraftOrdersDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final draftProvider = Provider.of<DraftOrderProvider>(ctx);
        final cartProvider = Provider.of<CartProvider>(ctx, listen: false);
        final productProvider = Provider.of<ProductProvider>(ctx, listen: false);
        final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
        final currentStoreId = authProvider.currentStore?.id;
        final pending = draftProvider.getPendingOrdersForStore(currentStoreId);

        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Pesanan Masuk Pembeli (${pending.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const Divider(),
              if (pending.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('Belum ada pesanan masuk dari pembeli.', style: TextStyle(color: Colors.grey)),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: pending.length,
                    itemBuilder: (context, index) {
                      final order = pending[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          title: Text('${order.orderNumber} • ${order.customerName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${order.items.length} Item • Total: ${CurrencyFormatter.format(order.totalAmount)}'),
                          trailing: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                            icon: const Icon(Icons.download_rounded, size: 16),
                            label: const Text('PROSES BAYAR'),
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await draftProvider.importDraftToCart(order, cartProvider, productProvider.products);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Pesanan ${order.orderNumber} dimuat ke keranjang!'), backgroundColor: Colors.green),
                                );
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const CartScreen()),
                                );
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openBarcodeScanner() async {
    final barcode = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );

    if (barcode != null && barcode.isNotEmpty && mounted) {
      final productProvider = context.read<ProductProvider>();
      final product = await productProvider.findByBarcode(barcode);

      if (product != null) {
        if (product.stock > 0) {
          context.read<CartProvider>().addToCart(product);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${product.name} ditambahkan ke keranjang'),
              backgroundColor: AppColors.primary,
              duration: const Duration(seconds: 1),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Stok ${product.name} habis!'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Produk dengan barcode $barcode tidak ditemukan'),
            backgroundColor: AppColors.accentAmber,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final categoryProvider = context.watch<CategoryProvider>();
    final authProvider = context.watch<AuthProvider>();
    final cart = context.watch<CartProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final storeName = authProvider.currentStore?.name ?? 'Cabang Utama';
    final cashierSlot = authProvider.currentUser?.cashierNumber != null
        ? 'Kasir ${authProvider.currentUser!.cashierNumber}'
        : 'Terminal 1';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.point_of_sale_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    storeName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(
              '$cashierSlot • ${authProvider.currentUser?.name ?? 'Kasir'}',
              style: TextStyle(fontSize: 11, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          // Pending Customer Draft Orders Badge (Only for Kasir & filtered strictly by store)
          if (!authProvider.isAdmin)
            Consumer<DraftOrderProvider>(
              builder: (context, draftProvider, child) {
                final pendingForStore = draftProvider.getPendingOrdersForStore(authProvider.currentStore?.id);
                final pendingCount = pendingForStore.length;
                return Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_active_rounded, color: Colors.orange),
                      tooltip: 'Pesanan Masuk Pembeli',
                      onPressed: _showPendingDraftOrdersDialog,
                    ),
                    if (pendingCount > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$pendingCount',
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          // Store-Level Product Addition Shortcut
          IconButton(
            icon: const Icon(Icons.add_shopping_cart, color: AppColors.primary),
            tooltip: 'Tambah Item Toko',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddEditProductScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
            tooltip: 'Scan Barcode',
            onPressed: _openBarcodeScanner,
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Search & Filter Header
              Container(
                padding: const EdgeInsets.all(16),
                color: isDark ? AppColors.surfaceDark : Colors.white,
                child: Column(
                  children: [
                    // Search Bar
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Cari produk atau scan barcode...',
                        prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  productProvider.setSearchQuery('');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (val) => productProvider.setSearchQuery(val),
                    ),
                    const SizedBox(height: 12),

                    // Category Horizontal List
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _buildCategoryChip(
                            context,
                            id: null,
                            label: 'Semua',
                            isSelected: productProvider.selectedCategoryId == null,
                          ),
                          ...categoryProvider.categories.map((cat) {
                            return _buildCategoryChip(
                              context,
                              id: cat.id,
                              label: cat.name,
                              isSelected: productProvider.selectedCategoryId == cat.id,
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Product Visual Grid
              Expanded(
                child: productProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : productProvider.products.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                Text(
                                  'Produk tidak ditemukan di toko ini',
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                                ),
                              ],
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.only(
                              left: 16,
                              right: 16,
                              top: 16,
                              bottom: 100, // Margin for sticky cart bar
                            ),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.85,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            itemCount: productProvider.products.length,
                            itemBuilder: (context, index) {
                              final product = productProvider.products[index];
                              return ProductCard(
                                product: product,
                                onTap: () {
                                  cart.addToCart(product);
                                },
                              );
                            },
                          ),
              ),
            ],
          ),

          // Sticky Cart Bar (Bottom Floating)
          if (cart.items.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${cart.itemCount} Item',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Total Belanja',
                                style: TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                              Text(
                                CurrencyFormatter.format(cart.grandTotal),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Row(
                        children: [
                          Text(
                            'Lihat Keranjang',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 14),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(
    BuildContext context, {
    required int? id,
    required String label,
    required bool isSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) {
          context.read<ProductProvider>().setSelectedCategory(id);
        },
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : null,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        showCheckmark: false,
      ),
    );
  }
}
