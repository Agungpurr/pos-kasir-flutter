import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/company_store_provider.dart';
import '../../providers/printer_provider.dart';
import '../../providers/store_provider.dart';
import '../../providers/transaction_provider.dart';
import '../settings/pin_dialog.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final storeId = auth.isAdmin ? null : auth.currentStore?.id;
      context.read<TransactionProvider>().loadTransactions(storeId: storeId);
      context.read<CompanyStoreProvider>().loadCompaniesAndStores();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showDetailDialog(TransactionModel txn) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(txn.invoiceNumber, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: txn.isVoid ? AppColors.danger.withOpacity(0.1) : AppColors.primaryBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                txn.status.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: txn.isVoid ? AppColors.danger : AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tanggal: ${DateFormatter.formatDateTime(DateTime.parse(txn.transactionDate))}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              Text('Kasir: ${txn.cashierName}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const Divider(height: 20),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: txn.items.length,
                  itemBuilder: (context, idx) {
                    final item = txn.items[idx];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text('${item.productName} (${item.quantity}x)', style: const TextStyle(fontSize: 13)),
                          ),
                          Text(CurrencyFormatter.format(item.subtotal), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total:', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(CurrencyFormatter.format(txn.grandTotal), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Metode: ${txn.paymentMethod.toUpperCase()}', style: const TextStyle(fontSize: 12)),
                  Text('Kembali: ${CurrencyFormatter.format(txn.changeAmount)}', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          if (!txn.isVoid) ...[
            IconButton(
              icon: const Icon(Icons.print_rounded, color: AppColors.primary),
              tooltip: 'Cetak Struk',
              onPressed: () async {
                final store = context.read<StoreProvider>().storeSetting;
                if (store != null) {
                  final success = await context.read<PrinterProvider>().printReceipt(txn, store);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(success ? 'Struk berhasil dicetak' : 'Gagal mencetak struk'),
                        backgroundColor: success ? AppColors.success : AppColors.danger,
                      ),
                    );
                  }
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.cancel_outlined, color: AppColors.danger),
              tooltip: 'Void / Batalkan Transaksi',
              onPressed: () async {
                final verified = await showDialog<bool>(
                  context: context,
                  builder: (_) => const PinDialog(title: 'PIN Admin untuk Void Transaksi'),
                );

                if (verified == true && mounted) {
                  final res = await context.read<TransactionProvider>().voidTransaction(txn.id!);
                  if (mounted) {
                    Navigator.pop(context); // Close detail dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(res ? 'Transaksi berhasil dibatalkan (Stok dikembalikan)' : 'Gagal batalkan transaksi'),
                        backgroundColor: res ? AppColors.success : AppColors.danger,
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final txnProvider = context.watch<TransactionProvider>();
    final auth = context.watch<AuthProvider>();
    final storeProvider = context.watch<CompanyStoreProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          if (auth.isAdmin)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: isDark ? AppColors.surfaceDark : Colors.white,
              child: Row(
                children: [
                  const Icon(Icons.storefront_rounded, size: 20, color: AppColors.primary),
                  const SizedBox(width: 8),
                  const Text('Filter Toko:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      value: txnProvider.selectedStoreId,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua Toko Cabang'),
                        ),
                        ...storeProvider.stores.map((s) => DropdownMenuItem<int?>(
                          value: s.id,
                          child: Text(s.name),
                        )),
                      ],
                      onChanged: (selectedStoreId) {
                        txnProvider.setStoreFilter(selectedStoreId);
                      },
                    ),
                  ),
                ],
              ),
            ),
          // Search & Filter
          Container(
            padding: const EdgeInsets.all(16),
            color: isDark ? AppColors.surfaceDark : Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari No Faktur atau Kasir...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => txnProvider.setSearchQuery(val),
            ),
          ),

          // Transaction List
          Expanded(
            child: txnProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : txnProvider.transactions.isEmpty
                    ? const Center(child: Text('Belum ada riwayat transaksi'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: txnProvider.transactions.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final txn = txnProvider.transactions[index];
                          return Container(
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.surfaceDark : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: txn.isVoid ? AppColors.danger.withOpacity(0.4) : (isDark ? AppColors.borderDark : AppColors.borderLight),
                              ),
                            ),
                            child: ListTile(
                              onTap: () => _showDetailDialog(txn),
                              leading: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: txn.isVoid ? AppColors.danger.withOpacity(0.1) : AppColors.primaryBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  txn.isVoid ? Icons.cancel_outlined : Icons.receipt_long_rounded,
                                  color: txn.isVoid ? AppColors.danger : AppColors.primary,
                                ),
                              ),
                              title: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(txn.invoiceNumber, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text(
                                    CurrencyFormatter.format(txn.grandTotal),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: txn.isVoid ? AppColors.danger : AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(DateFormatter.formatDateTime(DateTime.parse(txn.transactionDate)), style: const TextStyle(fontSize: 11)),
                                  Text('${txn.paymentMethod.toUpperCase()} • ${txn.items.length} Item', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
