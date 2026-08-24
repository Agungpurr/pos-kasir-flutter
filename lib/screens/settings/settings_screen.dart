import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/store_provider.dart';
import '../admin/store_management_screen.dart';
import '../auth/login_screen.dart';
import '../kiosk/customer_kiosk_screen.dart';
import 'pin_dialog.dart';
import 'printer_setting_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _addressController;
  late TextEditingController _phoneController;
  late TextEditingController _footerController;

  @override
  void initState() {
    super.initState();
    final store = context.read<StoreProvider>().storeSetting;
    _nameController = TextEditingController(text: store?.storeName ?? '');
    _addressController = TextEditingController(text: store?.storeAddress ?? '');
    _phoneController = TextEditingController(text: store?.storePhone ?? '');
    _footerController = TextEditingController(text: store?.receiptFooter ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  Future<void> _saveStoreProfile() async {
    final storeProvider = context.read<StoreProvider>();
    final currentStore = storeProvider.storeSetting;
    if (currentStore == null) return;

    final updated = currentStore.copyWith(
      storeName: _nameController.text.trim(),
      storeAddress: _addressController.text.trim(),
      storePhone: _phoneController.text.trim(),
      receiptFooter: _footerController.text.trim(),
    );

    final ok = await storeProvider.updateStoreSetting(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Profil toko disimpan' : 'Gagal menyimpan profil toko',
          ),
          backgroundColor: ok ? AppColors.success : AppColors.danger,
        ),
      );
    }
  }

  Future<void> _changePin() async {
    final verified = await showDialog<bool>(
      context: context,
      builder: (_) => const PinDialog(title: 'PIN Admin Lama'),
    );

    if (verified == true && mounted) {
      final pinCtrl = TextEditingController();
      final newPin = await showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Masukkan PIN Admin Baru'),
          content: TextField(
            controller: pinCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            obscureText: true,
            decoration: InputDecoration(
              hintText: 'PIN 6 Digit Baru',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, pinCtrl.text.trim()),
              child: const Text('Simpan'),
            ),
          ],
        ),
      );

      if (newPin != null && newPin.length >= 4 && mounted) {
        final storeProvider = context.read<StoreProvider>();
        final store = storeProvider.storeSetting;
        if (store != null) {
          await storeProvider.updateStoreSetting(
            store.copyWith(adminPin: newPin),
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('PIN Admin berhasil diperbarui!'),
                backgroundColor: AppColors.success,
              ),
            );
          }
        }
      }
    }
  }

  Future<void> _backupDatabase() async {
    final storeProvider = context.read<StoreProvider>();
    final path = await storeProvider.exportBackup();
    if (path != null) {
      Share.shareXFiles([XFile(path)], text: 'Backup Database POS Kasir');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreProvider>().storeSetting;
    final authProvider = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pengaturan Toko & Aplikasi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Session Card
            Card(
              color: AppColors.primary.withOpacity(0.08),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: Text(
                    authProvider.currentUser?.name.substring(0, 1).toUpperCase() ?? 'U',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(
                  authProvider.currentUser?.name ?? 'Pengguna Belum Login',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Role: ${authProvider.currentUser?.role.toUpperCase() ?? 'TAMU'}'
                  '${authProvider.currentStore != null ? " • ${authProvider.currentStore!.name}" : ""}',
                ),
                trailing: authProvider.isLoggedIn
                    ? IconButton(
                        icon: const Icon(Icons.logout, color: Colors.red),
                        onPressed: () {
                          authProvider.logout();
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                          );
                        },
                      )
                    : ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                          );
                        },
                        child: const Text('Login'),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Store Profile Form Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.store_rounded, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Profil Toko (Tampil di Struk)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Nama Toko',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _addressController,
                    decoration: InputDecoration(
                      labelText: 'Alamat Toko',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    decoration: InputDecoration(
                      labelText: 'No. Telepon / WhatsApp',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _footerController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Pesan Footer Struk',
                      hintText: 'Terima kasih telah berbelanja!',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saveStoreProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('SIMPAN PROFIL TOKO'),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Navigation Settings Options
            const Text(
              'Manajemen & Keamanan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: Colors.purple,
                    ),
                    title: const Text('Mode E-Menu Pembeli (Self-Service)'),
                    subtitle: const Text(
                      'Tampilan katalog & kirim pesanan mandiri bagi pembeli',
                    ),
                    trailing: const Icon(
                      Icons.open_in_new_rounded,
                      size: 18,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CustomerKioskScreen(),
                        ),
                      );
                    },
                  ),
                  if (authProvider.isAdmin) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text('Manajemen Toko & Kuota Kasir'),
                      subtitle: const Text(
                        'Kelola toko cabang & limit kasir (Khusus Admin Induk)',
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StoreManagementScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.print_rounded,
                      color: AppColors.primary,
                    ),
                    title: const Text('Printer Bluetooth Thermal'),
                    subtitle: const Text(
                      'Hubungkan & atur ukuran struk (58mm/80mm)',
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PrinterSettingScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.lock_reset_rounded,
                      color: AppColors.accentAmber,
                    ),
                    title: const Text('Ubah PIN Admin'),
                    subtitle: Text('PIN Aktif: ${store?.adminPin ?? '123456'}'),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: _changePin,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.backup_rounded,
                      color: AppColors.accentBlue,
                    ),
                    title: const Text('Backup Database SQLite'),
                    subtitle: const Text(
                      'Ekspor file pos_kasir.db ke storage/drive',
                    ),
                    trailing: const Icon(Icons.share_rounded, size: 18),
                    onTap: _backupDatabase,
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
