import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/company_store_provider.dart';
import '../../models/store_model.dart';
import 'widgets/store_qr_dialog.dart';

class StoreManagementScreen extends StatefulWidget {
  const StoreManagementScreen({super.key});

  @override
  State<StoreManagementScreen> createState() => _StoreManagementScreenState();
}

class _StoreManagementScreenState extends State<StoreManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (!auth.isAdmin) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Akses ditolak: Menu Manajemen Toko hanya untuk Admin Induk!'), backgroundColor: Colors.red),
        );
        return;
      }
      Provider.of<CompanyStoreProvider>(context, listen: false).loadCompaniesAndStores();
    });
  }

  void _showAddStoreDialog() {
    final nameController = TextEditingController();
    final codeController = TextEditingController(text: 'STR-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}');
    final addressController = TextEditingController();
    final phoneController = TextEditingController();
    int selectedMaxCashiers = 3;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.storefront, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text('Tambah Toko Cabang Baru'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Toko / Cabang',
                        hintText: 'Misal: Cabang Dago',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: codeController,
                      decoration: const InputDecoration(
                        labelText: 'Kode Toko',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: addressController,
                      decoration: const InputDecoration(
                        labelText: 'Alamat',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'No. Telp',
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: selectedMaxCashiers,
                      decoration: const InputDecoration(
                        labelText: 'Kuota Maksimum Kasir (Limit 1-3)',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('1 Kasir')),
                        DropdownMenuItem(value: 2, child: Text('2 Kasir')),
                        DropdownMenuItem(value: 3, child: Text('3 Kasir (Maksimum)')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedMaxCashiers = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final code = codeController.text.trim();
                    if (name.isEmpty || code.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Nama dan Kode Toko wajib diisi!'), backgroundColor: Colors.orange),
                      );
                      return;
                    }
                    final provider = Provider.of<CompanyStoreProvider>(context, listen: false);
                    final success = await provider.addStore(
                      companyId: 1,
                      name: name,
                      code: code,
                      address: addressController.text.trim(),
                      phone: phoneController.text.trim(),
                      maxCashiers: selectedMaxCashiers,
                    );
                    if (mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success ? 'Toko cabang berhasil ditambahkan!' : provider.errorMessage ?? 'Gagal menambah toko!'),
                          backgroundColor: success ? Colors.green : Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Simpan Toko'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddCashierDialog(StoreModel store) {
    final nameController = TextEditingController();
    final usernameController = TextEditingController();
    final pinController = TextEditingController(text: '123456');
    int cashierNumber = 1;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Tambah Kasir (${store.name})'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Limit Kuota Kasir Toko: ${store.maxCashiers} Kasir',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Nama Kasir'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: usernameController,
                      decoration: const InputDecoration(labelText: 'Username Login'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: pinController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'PIN / Password'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: cashierNumber,
                      decoration: const InputDecoration(labelText: 'Slot Terminal Kasir'),
                      items: List.generate(
                        store.maxCashiers,
                        (index) => DropdownMenuItem(
                          value: index + 1,
                          child: Text('Kasir Slot ${index + 1}'),
                        ),
                      ),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => cashierNumber = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final username = usernameController.text.trim();
                    final pin = pinController.text.trim();
                    if (name.isEmpty || username.isEmpty || pin.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Harap lengkapi seluruh field!'), backgroundColor: Colors.orange),
                      );
                      return;
                    }
                    final provider = Provider.of<CompanyStoreProvider>(context, listen: false);
                    final success = await provider.registerCashierUser(
                      companyId: store.companyId,
                      storeId: store.id!,
                      name: name,
                      username: username,
                      pin: pin,
                      cashierNumber: cashierNumber,
                    );
                    if (mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success ? 'Akun Kasir $cashierNumber berhasil dibuat!' : provider.errorMessage ?? 'Gagal membuat akun!'),
                          backgroundColor: success ? Colors.green : Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Daftarkan Kasir'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CompanyStoreProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Toko & Kuota Kasir'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => provider.loadCompaniesAndStores(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddStoreDialog,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_business, color: Colors.white),
        label: const Text('Tambah Cabang', style: TextStyle(color: Colors.white)),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : provider.stores.isEmpty
              ? const Center(child: Text('Belum ada cabang toko terdaftar.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: provider.stores.length,
                  itemBuilder: (context, index) {
                    final store = provider.stores[index];
                    final storeCashiers = provider.users.where((u) => u.storeId == store.id && u.role == 'kasir').toList();

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withOpacity(0.1),
                          child: const Icon(Icons.store, color: AppColors.primary),
                        ),
                        title: Text(
                          store.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        subtitle: Text('${store.code} • Max Kuota: ${store.maxCashiers} Kasir'),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: storeCashiers.length >= store.maxCashiers ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: storeCashiers.length >= store.maxCashiers ? Colors.red : Colors.green,
                            ),
                          ),
                          child: Text(
                            '${storeCashiers.length} / ${store.maxCashiers} Kasir',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: storeCashiers.length >= store.maxCashiers ? Colors.red : Colors.green,
                            ),
                          ),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (store.address != null && store.address!.isNotEmpty)
                                  Text('Alamat: ${store.address}', style: const TextStyle(color: Colors.grey)),
                                if (store.phone != null && store.phone!.isNotEmpty)
                                  Text('Telp: ${store.phone}', style: const TextStyle(color: Colors.grey)),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder: (_) => StoreQrDialog(store: store),
                                        );
                                      },
                                      icon: const Icon(Icons.qr_code_2, size: 16),
                                      label: const Text('QR Code Toko'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.purple,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: storeCashiers.length >= store.maxCashiers ? null : () => _showAddCashierDialog(store),
                                      icon: const Icon(Icons.person_add, size: 16),
                                      label: const Text('Tambah Kasir'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(),
                                if (storeCashiers.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.all(8.0),
                                    child: Text('Belum ada kasir terdaftar di cabang ini.', style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)),
                                  )
                                else
                                  ...storeCashiers.map(
                                    (u) => ListTile(
                                      dense: true,
                                      leading: const Icon(Icons.badge, color: Colors.blue),
                                      title: Text('${u.name} (Kasir ${u.cashierNumber ?? 1})'),
                                      subtitle: Text('Username: ${u.username}'),
                                      trailing: const Icon(Icons.check_circle, color: Colors.green, size: 18),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
