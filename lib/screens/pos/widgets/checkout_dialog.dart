import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/transaction_provider.dart';
import 'payment_success_dialog.dart';

class CheckoutDialog extends StatefulWidget {
  const CheckoutDialog({super.key});

  @override
  State<CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<CheckoutDialog> {
  final TextEditingController _payController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    final cart = context.read<CartProvider>();
    if (cart.payAmount > 0) {
      _payController.text = cart.payAmount.toStringAsFixed(0);
    }
    if (cart.discountAmount > 0) {
      _discountController.text = cart.discountAmount.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _payController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  void _setPresetAmount(double amount) {
    final cart = context.read<CartProvider>();
    cart.setPayAmount(amount);
    _payController.text = amount.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final presetAmounts = [
      cart.grandTotal,
      10000.0,
      20000.0,
      50000.0,
      100000.0,
    ].where((amt) => amt >= cart.grandTotal).toSet().toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pembayaran',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),

              // Total Summary
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    const Text(
                      'TOTAL TAGIHAN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.format(cart.grandTotal),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Metode Pembayaran
              const Text(
                'Metode Pembayaran',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildPaymentChip(context, 'cash', 'Tunai', Icons.money_rounded),
                  const SizedBox(width: 8),
                  _buildPaymentChip(context, 'qris', 'QRIS', Icons.qr_code_2_rounded),
                  const SizedBox(width: 8),
                  _buildPaymentChip(context, 'transfer', 'Transfer', Icons.account_balance_rounded),
                ],
              ),

              const SizedBox(height: 16),

              // Diskon Transaksi
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _discountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Diskon (Rp)',
                        prefixText: 'Rp ',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (val) {
                        final amt = double.tryParse(val) ?? 0.0;
                        cart.setDiscountAmount(amt);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  // PPN Toggle Chip
                  ChoiceChip(
                    label: Text('PPN ${cart.taxPercent > 0 ? '11%' : '0%'}'),
                    selected: cart.taxPercent > 0,
                    onSelected: (selected) {
                      cart.setTaxPercent(selected ? 11.0 : 0.0);
                    },
                    selectedColor: AppColors.primary.withOpacity(0.2),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Nominal Bayar Input (if cash)
              if (cart.paymentMethod == 'cash') ...[
                TextField(
                  controller: _payController,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Uang Diterima (Rp)',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  onChanged: (val) {
                    final amt = double.tryParse(val) ?? 0.0;
                    cart.setPayAmount(amt);
                  },
                ),
                const SizedBox(height: 10),

                // Preset Buttons
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: presetAmounts.map((amt) {
                    final isUangPas = amt == cart.grandTotal;
                    return ActionChip(
                      label: Text(
                        isUangPas ? 'Uang Pas' : CurrencyFormatter.format(amt),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isUangPas ? FontWeight.bold : FontWeight.normal,
                          color: isUangPas ? AppColors.primary : null,
                        ),
                      ),
                      backgroundColor: isUangPas ? AppColors.primaryBg : null,
                      onPressed: () => _setPresetAmount(amt),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                // Kembalian Info Card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: cart.isPayEnough ? AppColors.success : AppColors.danger,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cart.isPayEnough ? 'Kembalian:' : 'Uang Kurang:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: cart.isPayEnough ? AppColors.success : AppColors.danger,
                        ),
                      ),
                      Text(
                        cart.isPayEnough
                            ? CurrencyFormatter.format(cart.changeAmount)
                            : CurrencyFormatter.format(cart.grandTotal - cart.payAmount),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: cart.isPayEnough ? AppColors.success : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (cart.paymentMethod == 'qris') ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.qr_code_2_rounded, size: 100, color: AppColors.primary),
                      const SizedBox(height: 8),
                      const Text(
                        'Scan QRIS Toko',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                      Text(
                        'Pastikan pelanggan telah mentransfer ${CurrencyFormatter.format(cart.grandTotal)}',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_isProcessing || (cart.paymentMethod == 'cash' && !cart.isPayEnough))
                      ? null
                      : () async {
                          setState(() => _isProcessing = true);
                          if (cart.paymentMethod != 'cash') {
                            cart.setPayAmount(cart.grandTotal);
                          }

                          final txnProvider = context.read<TransactionProvider>();
                          final txn = await txnProvider.processCheckout(cart);

                          if (mounted) {
                            setState(() => _isProcessing = false);
                            Navigator.pop(context); // Close checkout dialog

                            if (txn != null) {
                              showDialog(
                                context: context,
                                barrierDismissible: false,
                                builder: (_) => PaymentSuccessDialog(transaction: txn),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'KONFIRMASI BAYAR',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentChip(
    BuildContext context,
    String value,
    String label,
    IconData icon,
  ) {
    final cart = context.watch<CartProvider>();
    final isSelected = cart.paymentMethod == value;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          cart.setPaymentMethod(value);
          if (value != 'cash') {
            cart.setPayAmount(cart.grandTotal);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.grey.shade400,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
