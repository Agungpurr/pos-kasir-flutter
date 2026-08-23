import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../models/category_model.dart';

class CategoryProvider extends ChangeNotifier {
  List<CategoryModel> _categories = [];
  bool _isLoading = false;

  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;

  Future<void> loadCategories() async {
    _isLoading = true;
    notifyListeners();

    try {
      _categories = await DatabaseHelper.instance.getCategories();
    } catch (e) {
      debugPrint('Error loading categories: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addCategory(String name, {String iconName = 'category'}) async {
    try {
      final newCat = CategoryModel(
        name: name,
        iconName: iconName,
        createdAt: DateTime.now().toIso8601String(),
      );
      await DatabaseHelper.instance.insertCategory(newCat);
      await loadCategories();
      return true;
    } catch (e) {
      debugPrint('Error adding category: $e');
      return false;
    }
  }

  Future<bool> updateCategory(CategoryModel category) async {
    try {
      await DatabaseHelper.instance.updateCategory(category);
      await loadCategories();
      return true;
    } catch (e) {
      debugPrint('Error updating category: $e');
      return false;
    }
  }

  Future<bool> deleteCategory(int id) async {
    try {
      await DatabaseHelper.instance.deleteCategory(id);
      await loadCategories();
      return true;
    } catch (e) {
      debugPrint('Error deleting category: $e');
      return false;
    }
  }
}
