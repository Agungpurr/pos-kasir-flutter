import 'dart:io';
import 'package:excel/excel.dart' as excel_pkg;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/company_store_provider.dart';
import '../../providers/transaction_provider.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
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

  Future<void> _exportToExcel() async {
    final txnProvider = context.read<TransactionProvider>();
    final txns = txnProvider.completedTransactions;

    var excel = excel_pkg.Excel.createExcel();
    excel_pkg.Sheet sheetObject = excel['Laporan Penjualan'];
    excel.delete('Sheet1');

    // Header Row
    sheetObject.appendRow([
      excel_pkg.TextCellValue('No. Faktur'),
      excel_pkg.TextCellValue('Tanggal'),
      excel_pkg.TextCellValue('Kasir'),
      excel_pkg.TextCellValue('Subtotal'),
      excel_pkg.TextCellValue('Diskon'),
      excel_pkg.TextCellValue('PPN'),
      excel_pkg.TextCellValue('Grand Total'),
      excel_pkg.TextCellValue('Metode Bayar'),
      excel_pkg.TextCellValue('Profit Bersih'),
    ]);

    for (var t in txns) {
      sheetObject.appendRow([
        excel_pkg.TextCellValue(t.invoiceNumber),
        excel_pkg.TextCellValue(t.transactionDate),
        excel_pkg.TextCellValue(t.cashierName),
        excel_pkg.DoubleCellValue(t.totalAmount),
        excel_pkg.DoubleCellValue(t.discountAmount),
        excel_pkg.DoubleCellValue(t.taxAmount),
        excel_pkg.DoubleCellValue(t.grandTotal),
        excel_pkg.TextCellValue(t.paymentMethod),
        excel_pkg.DoubleCellValue(t.totalProfit),
      ]);
    }

    final dir = await getApplicationDocumentsDirectory();
    final filePath = '${dir.path}/Laporan_Penjualan_${DateTime.now().millisecondsSinceEpoch}.xlsx';
    final fileBytes = excel.save();

    if (fileBytes != null) {
      File(filePath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(fileBytes);

      Share.shareXFiles([XFile(filePath)], text: 'Laporan Penjualan POS');
    }
  }

  @override
  Widget build(BuildContext context) {
    final txnProvider = context.watch<TransactionProvider>();
    final auth = context.watch<AuthProvider>();
    final storeProvider = context.watch<CompanyStoreProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan & Analitik', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined, color: AppColors.primary),
            tooltip: 'Ekspor Excel',
            onPressed: _exportToExcel,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (auth.isAdmin)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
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
            // KPI Summary Cards
            Row(
              children: [
                Expanded(
                  child: _buildKpiCard(
                    context,
                    title: 'Total Omzet',
                    value: CurrencyFormatter.format(txnProvider.totalRevenue),
                    icon: Icons.payments_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildKpiCard(
                    context,
                    title: 'Estimasi Profit',
                    value: CurrencyFormatter.format(txnProvider.totalProfit),
                    icon: Icons.trending_up_rounded,
                    color: AppColors.accentAmber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildKpiCard(
              context,
              title: 'Total Transaksi Sukses',
              value: '${txnProvider.totalTransactionCount} Transaksi',
              icon: Icons.receipt_long_rounded,
              color: AppColors.accentBlue,
              isFullWidth: true,
            ),

            const SizedBox(height: 24),

            // Sales Chart Container
            const Text(
              'Grafik Ringkasan Penjualan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              height: 220,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: (txnProvider.totalRevenue > 0 ? txnProvider.totalRevenue * 1.2 : 100000),
                  barTouchData: BarTouchData(enabled: true),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (val, meta) {
                          return Text(
                            'Trx ${val.toInt() + 1}',
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: txnProvider.completedTransactions.take(5).toList().asMap().entries.map((entry) {
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: entry.value.grandTotal,
                          color: AppColors.primary,
                          width: 18,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Top Items Summary
            const Text(
              'Rincian Transaksi Terbaru',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: txnProvider.completedTransactions.take(5).length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final t = txnProvider.completedTransactions[idx];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.invoiceNumber, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('${t.items.length} Barang • ${t.paymentMethod.toUpperCase()}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                      Text(
                        CurrencyFormatter.format(t.grandTotal),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    bool isFullWidth = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: isFullWidth ? 18 : 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
