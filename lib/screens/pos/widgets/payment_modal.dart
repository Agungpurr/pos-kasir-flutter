import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';

class PaymentModalResult {
  final String paymentMethod; // 'cash', 'qris', 'payment_gateway'
  final String? paymentChannel;
  final double payAmount;
  final double changeAmount;
  final String? gatewayRef;

  PaymentModalResult({
    required this.paymentMethod,
    this.paymentChannel,
    required this.payAmount,
    required this.changeAmount,
    this.gatewayRef,
  });
}

class PaymentModal extends StatefulWidget {
  final double grandTotal;
  final bool allowCash;

  const PaymentModal({
    super.key,
    required this.grandTotal,
    this.allowCash = true,
  });

  @override
  State<PaymentModal> createState() => _PaymentModalState();
}

class _PaymentModalState extends State<PaymentModal> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _cashController = TextEditingController();

  // Cash State
  double _payAmount = 0.0;

  // QRIS State
  int _qrisCountdown = 300; // 5 minutes
  Timer? _qrisTimer;

  // Payment Gateway State
  String _selectedGatewayChannel = 'gopay';
  bool _isGatewayProcessing = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.allowCash ? 3 : 2, vsync: this);
    _payAmount = widget.grandTotal;
    _cashController.text = widget.grandTotal.toStringAsFixed(0);
    _startQrisTimer();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _cashController.dispose();
    _qrisTimer?.cancel();
    super.dispose();
  }

  void _startQrisTimer() {
    _qrisTimer?.cancel();
    _qrisCountdown = 300;
    _qrisTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_qrisCountdown > 0) {
        setState(() => _qrisCountdown--);
      } else {
        timer.cancel();
      }
    });
  }

  String get _formattedCountdown {
    final minutes = (_qrisCountdown ~/ 60).toString().padLeft(2, '0');
    final seconds = (_qrisCountdown % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  double get _changeAmount => (_payAmount - widget.grandTotal).clamp(0.0, double.infinity);

  void _setCash(double val) {
    setState(() {
      _payAmount = val;
      _cashController.text = val.toStringAsFixed(0);
    });
  }

  void _processPayment(String method, {String? channel, String? gatewayRef}) {
    if (method == 'cash' && _payAmount < widget.grandTotal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Uang pembayaran masih kurang!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      PaymentModalResult(
        paymentMethod: method,
        paymentChannel: channel ?? (method == 'cash' ? 'cash' : 'qris'),
        payAmount: method == 'cash' ? _payAmount : widget.grandTotal,
        changeAmount: method == 'cash' ? _changeAmount : 0.0,
        gatewayRef: gatewayRef ?? 'REF-${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 600),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Pilih Metode Pembayaran',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total Tagihan: ${CurrencyFormatter.format(widget.grandTotal)}',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            // Tab Bar
            TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: AppColors.primary,
              tabs: [
                if (widget.allowCash) const Tab(icon: Icon(Icons.money), text: 'Cash / Tunai'),
                const Tab(icon: Icon(Icons.qr_code_2), text: 'QRIS'),
                const Tab(icon: Icon(Icons.account_balance_wallet), text: 'E-Wallet / VA'),
              ],
            ),

            // Tab View Body
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  if (widget.allowCash)
                    // Tab 1: Cash
                    Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _cashController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Jumlah Uang Diterima (Rp)',
                            prefixText: 'Rp ',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onChanged: (val) {
                            setState(() {
                              _payAmount = double.tryParse(val) ?? 0.0;
                            });
                          },
                        ),
                        const SizedBox(height: 12),

                        // Quick Cash Buttons
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              label: const Text('Uang Pas'),
                              onPressed: () => _setCash(widget.grandTotal),
                            ),
                            ActionChip(
                              label: const Text('Rp 10.000'),
                              onPressed: () => _setCash(10000),
                            ),
                            ActionChip(
                              label: const Text('Rp 20.000'),
                              onPressed: () => _setCash(20000),
                            ),
                            ActionChip(
                              label: const Text('Rp 50.000'),
                              onPressed: () => _setCash(50000),
                            ),
                            ActionChip(
                              label: const Text('Rp 100.000'),
                              onPressed: () => _setCash(100000),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Change Info Container
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _payAmount >= widget.grandTotal ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _payAmount >= widget.grandTotal ? Colors.green : Colors.red),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Kembalian:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              Text(
                                CurrencyFormatter.format(_changeAmount),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _payAmount >= widget.grandTotal ? Colors.green : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),

                        ElevatedButton(
                          onPressed: () => _processPayment('cash'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('KONFIRMASI BAYAR TUNAI', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ],
                    ),
                  ),

                  // Tab 2: QRIS
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10)],
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.qr_code_scanner, size: 140, color: Colors.black87),
                              const SizedBox(height: 8),
                              Text(
                                'Scan QRIS untuk Bayar ${CurrencyFormatter.format(widget.grandTotal)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.timer_outlined, color: Colors.orange, size: 18),
                            const SizedBox(width: 4),
                            Text('Berlaku: $_formattedCountdown', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                          ],
                        ),
                        const Spacer(),

                        ElevatedButton.icon(
                          onPressed: () => _processPayment('qris', channel: 'qris_dynamic'),
                          icon: const Icon(Icons.check_circle),
                          label: const Text('VERIFIKASI PEMBAYARAN QRIS', style: TextStyle(fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Tab 3: Payment Gateway (E-Wallet / VA)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Pilih Channel E-Wallet & Bank VA:', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),

                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('GoPay'),
                              selected: _selectedGatewayChannel == 'gopay',
                              onSelected: (_) => setState(() => _selectedGatewayChannel = 'gopay'),
                            ),
                            ChoiceChip(
                              label: const Text('OVO'),
                              selected: _selectedGatewayChannel == 'ovo',
                              onSelected: (_) => setState(() => _selectedGatewayChannel = 'ovo'),
                            ),
                            ChoiceChip(
                              label: const Text('DANA'),
                              selected: _selectedGatewayChannel == 'dana',
                              onSelected: (_) => setState(() => _selectedGatewayChannel = 'dana'),
                            ),
                            ChoiceChip(
                              label: const Text('ShopeePay'),
                              selected: _selectedGatewayChannel == 'shopeepay',
                              onSelected: (_) => setState(() => _selectedGatewayChannel = 'shopeepay'),
                            ),
                            ChoiceChip(
                              label: const Text('BCA Virtual Account'),
                              selected: _selectedGatewayChannel == 'bca_va',
                              onSelected: (_) => setState(() => _selectedGatewayChannel = 'bca_va'),
                            ),
                            ChoiceChip(
                              label: const Text('Mandiri VA'),
                              selected: _selectedGatewayChannel == 'mandiri_va',
                              onSelected: (_) => setState(() => _selectedGatewayChannel = 'mandiri_va'),
                            ),
                          ],
                        ),
                        const Spacer(),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isGatewayProcessing
                                ? null
                                : () async {
                                    setState(() => _isGatewayProcessing = true);
                                    await Future.delayed(const Duration(seconds: 1)); // Simulate Gateway callback
                                    if (mounted) {
                                      _processPayment('payment_gateway', channel: _selectedGatewayChannel);
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _isGatewayProcessing
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : Text('SIMULASI BAYAR VIA ${_selectedGatewayChannel.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
