import 'package:esc_pos_utils_updated/esc_pos_utils_updated.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/printer_provider.dart';

class PrinterSettingScreen extends StatefulWidget {
  const PrinterSettingScreen({super.key});

  @override
  State<PrinterSettingScreen> createState() => _PrinterSettingScreenState();
}

class _PrinterSettingScreenState extends State<PrinterSettingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PrinterProvider>().scanDevices();
    });
  }

  @override
  Widget build(BuildContext context) {
    final printer = context.watch<PrinterProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Printer Thermal'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => printer.scanDevices(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status Connection Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: printer.isConnected
                  ? AppColors.primaryBg
                  : AppColors.dangerBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: printer.isConnected
                    ? AppColors.primary
                    : AppColors.danger,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  printer.isConnected
                      ? Icons.bluetooth_connected_rounded
                      : Icons.bluetooth_disabled_rounded,
                  color: printer.isConnected
                      ? AppColors.primary
                      : AppColors.danger,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        printer.isConnected
                            ? 'Printer Terhubung'
                            : 'Printer Terputus',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: printer.isConnected
                              ? AppColors.primaryDark
                              : AppColors.danger,
                        ),
                      ),
                      if (printer.selectedDevice != null)
                        Text(
                          '${printer.selectedDevice!.name} (${printer.selectedDevice!.macAdress})',
                          style: const TextStyle(fontSize: 12),
                        ),
                    ],
                  ),
                ),
                if (printer.isConnected)
                  OutlinedButton(
                    onPressed: () => printer.disconnect(),
                    child: const Text('Putus'),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Paper Size Option
          const Text(
            'Ukuran Kertas Thermal',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: RadioListTile<PaperSize>(
                  title: const Text('58 mm'),
                  value: PaperSize.mm58,
                  groupValue: printer.paperSize,
                  onChanged: (val) {
                    if (val != null) printer.setPaperSize(val);
                  },
                ),
              ),
              Expanded(
                child: RadioListTile<PaperSize>(
                  title: const Text('80 mm'),
                  value: PaperSize.mm80,
                  groupValue: printer.paperSize,
                  onChanged: (val) {
                    if (val != null) printer.setPaperSize(val);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daftar Perangkat Bluetooth Pair',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              if (printer.isScanning)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (printer.devices.isEmpty && !printer.isScanning)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Tidak ada perangkat Bluetooth ditemukan.\nPastikan printer Bluetooth telah di-pair di pengaturan HP.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ...printer.devices.map((device) {
              final isThisConnected =
                  printer.isConnected &&
                  printer.selectedDevice?.macAdress == device.macAdress;

              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: const Icon(
                    Icons.print_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    device.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(device.macAdress),
                  trailing: ElevatedButton(
                    onPressed: isThisConnected
                        ? null
                        : () async {
                            final ok = await printer.connect(device);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'Berhasil terhubung'
                                        : 'Gagal terhubung',
                                  ),
                                  backgroundColor: ok
                                      ? AppColors.success
                                      : AppColors.danger,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isThisConnected
                          ? Colors.grey
                          : AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(isThisConnected ? 'Connected' : 'Hubungkan'),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
