import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/transaction_model.dart';
import '../../../providers/printer_provider.dart';
import '../../../providers/store_provider.dart';

class PaymentSuccessDialog extends StatelessWidget {
  final TransactionModel transaction;

  const PaymentSuccessDialog({
    super.key,
    required this.transaction,
  });

  String _generateReceiptText(BuildContext context) {
    final store = context.read<StoreProvider>().storeSetting;
    final storeName = store?.storeName ?? 'Toko Kasir Pintar';
    final address = store?.storeAddress ?? '';

    StringBuffer sb = StringBuffer();
    sb.writeln('================================');
    sb.writeln('        $storeName');
    if (address.isNotEmpty) sb.writeln('   $address');
    sb.writeln('================================');
    sb.writeln('No Faktur : ${transaction.invoiceNumber}');
    sb.writeln('Tanggal   : ${DateFormatter.formatDateTime(DateTime.parse(transaction.transactionDate))}');
    sb.writeln('Kasir     : ${transaction.cashierName}');
    sb.writeln('--------------------------------');

    for (var item in transaction.items) {
      sb.writeln('${item.productName}');
      sb.writeln('  ${item.quantity} x ${CurrencyFormatter.format(item.sellPrice)} = ${CurrencyFormatter.format(item.subtotal)}');
    }

    sb.writeln('--------------------------------');
    sb.writeln('Subtotal  : ${CurrencyFormatter.format(transaction.totalAmount)}');
    if (transaction.discountAmount > 0) {
      sb.writeln('Diskon    : -${CurrencyFormatter.format(transaction.discountAmount)}');
    }
    if (transaction.taxAmount > 0) {
      sb.writeln('PPN       : ${CurrencyFormatter.format(transaction.taxAmount)}');
    }
    sb.writeln('TOTAL     : ${CurrencyFormatter.format(transaction.grandTotal)}');
    sb.writeln('Bayar     : ${CurrencyFormatter.format(transaction.payAmount)} (${transaction.paymentMethod.toUpperCase()})');
    sb.writeln('Kembali   : ${CurrencyFormatter.format(transaction.changeAmount)}');
    sb.writeln('================================');
    if (store?.receiptFooter.isNotEmpty ?? false) {
      sb.writeln(store!.receiptFooter);
    }
    return sb.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.primaryBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 52,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pembayaran Berhasil!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              transaction.invoiceNumber,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 20),

            // Summary Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.surfaceDark
                    : AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Pembayaran', style: TextStyle(fontSize: 13)),
                      Text(
                        CurrencyFormatter.format(transaction.grandTotal),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Nominal Bayar', style: TextStyle(fontSize: 13)),
                      Text(CurrencyFormatter.format(transaction.payAmount)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Kembalian', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(
                        CurrencyFormatter.format(transaction.changeAmount),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accentAmber,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Action Buttons
            Consumer<PrinterProvider>(
              builder: (context, printer, child) {
                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final store = context.read<StoreProvider>().storeSetting;
                      if (store != null) {
                        final success = await printer.printReceipt(transaction, store);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                success
                                    ? 'Struk berhasil dicetak'
                                    : 'Gagal mencetak struk. Cek koneksi printer Bluetooth.',
                              ),
                              backgroundColor: success ? AppColors.success : AppColors.danger,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.print_rounded),
                    label: const Text('Cetak Struk Thermal'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final text = _generateReceiptText(context);
                      Share.share(text, subject: 'Struk ${transaction.invoiceNumber}');
                    },
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('Kirim Struk'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Selesai'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
