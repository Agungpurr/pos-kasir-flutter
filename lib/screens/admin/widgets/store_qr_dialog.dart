import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/store_model.dart';

class StoreQrDialog extends StatelessWidget {
  final StoreModel store;

  const StoreQrDialog({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final storeQrData = 'https://quickpos.app/menu?store_id=${store.id ?? 1}&code=${store.code}';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.qr_code_2, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text('QR Code E-Menu Toko', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  ],
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(),
            const SizedBox(height: 12),

            // Store Title
            Text(store.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text('Kode Toko: ${store.code}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 16),

            // Printable QR Code Widget Container
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade300),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10)],
              ),
              child: Column(
                children: [
                  QrImageView(
                    data: storeQrData,
                    version: QrVersions.auto,
                    size: 200.0,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 8),
                  const Text('SCAN UNTUK PESAN SELF-SERVICE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.1)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('QR Code disimulasikan untuk cetak stiker / PDF!'), backgroundColor: Colors.blue),
                      );
                    },
                    icon: const Icon(Icons.print),
                    label: const Text('CETAK STIKER'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('SELESAI'),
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
