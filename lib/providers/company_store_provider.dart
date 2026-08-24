import 'package:flutter/material.dart';
import '../core/database/database_helper.dart';
import '../models/company_model.dart';
import '../models/store_model.dart';
import '../models/user_model.dart';

class CompanyStoreProvider with ChangeNotifier {
  List<CompanyModel> _companies = [];
  List<StoreModel> _stores = [];
  List<UserModel> _users = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<CompanyModel> get companies => _companies;
  List<StoreModel> get stores => _stores;
  List<UserModel> get users => _users;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadCompaniesAndStores() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _companies = await DatabaseHelper.instance.getCompanies();
      _stores = await DatabaseHelper.instance.getStores();
      _users = await DatabaseHelper.instance.getUsers();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal memuat data toko & perusahaan: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addStore({
    required int companyId,
    required String name,
    required String code,
    String? address,
    String? phone,
    required int maxCashiers,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now().toIso8601String();
      final newStore = StoreModel(
        companyId: companyId,
        code: code,
        name: name,
        address: address,
        phone: phone,
        maxCashiers: maxCashiers.clamp(1, 3), // Strictly limit to 1..3 per PRD
        createdAt: now,
        updatedAt: now,
      );

      await DatabaseHelper.instance.insertStore(newStore);
      await loadCompaniesAndStores();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menambahkan toko cabang: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> registerCashierUser({
    required int companyId,
    required int storeId,
    required String name,
    required String username,
    required String pin,
    required int cashierNumber, // 1, 2, or 3
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now().toIso8601String();
      final newUser = UserModel(
        companyId: companyId,
        storeId: storeId,
        name: name,
        username: username,
        pinHash: pin,
        role: 'kasir',
        cashierNumber: cashierNumber,
        createdAt: now,
      );

      await DatabaseHelper.instance.insertUser(newUser);
      await loadCompaniesAndStores();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
