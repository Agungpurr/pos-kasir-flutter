import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../models/store_setting_model.dart';

class StoreProvider extends ChangeNotifier {
  StoreSettingModel? _storeSetting;
  bool _isLoading = false;

  StoreSettingModel? get storeSetting => _storeSetting;
  bool get isLoading => _isLoading;

  Future<void> loadStoreSetting() async {
    _isLoading = true;
    notifyListeners();

    try {
      _storeSetting = await DatabaseHelper.instance.getStoreSetting();
    } catch (e) {
      debugPrint('Error loading store settings: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool verifyPin(String pin) {
    if (_storeSetting == null) return pin == '123456';
    return _storeSetting!.adminPin == pin;
  }

  Future<bool> updateStoreSetting(StoreSettingModel newSetting) async {
    try {
      await DatabaseHelper.instance.updateStoreSetting(newSetting);
      _storeSetting = newSetting;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error updating store setting: $e');
      return false;
    }
  }

  Future<String?> exportBackup() async {
    try {
      return await DatabaseHelper.instance.exportDatabasePath();
    } catch (e) {
      debugPrint('Error exporting database: $e');
      return null;
    }
  }

  Future<bool> restoreBackup(String filePath) async {
    try {
      final success = await DatabaseHelper.instance.restoreDatabase(filePath);
      if (success) {
        await loadStoreSetting();
      }
      return success;
    } catch (e) {
      debugPrint('Error restoring database: $e');
      return false;
    }
  }
}
