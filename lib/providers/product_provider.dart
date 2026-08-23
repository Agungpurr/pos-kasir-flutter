import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../models/product_model.dart';

class ProductProvider extends ChangeNotifier {
  List<ProductModel> _products = [];
  bool _isLoading = false;
  String _searchQuery = '';
  int? _selectedCategoryId;

  List<ProductModel> get products => _products;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  int? get selectedCategoryId => _selectedCategoryId;

  List<ProductModel> get lowStockProducts =>
      _products.where((p) => p.isLowStock).toList();

  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();

    try {
      _products = await DatabaseHelper.instance.getProducts(
        query: _searchQuery,
        categoryId: _selectedCategoryId,
      );
    } catch (e) {
      debugPrint('Error loading products: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    loadProducts();
  }

  void setSelectedCategory(int? categoryId) {
    _selectedCategoryId = categoryId;
    loadProducts();
  }

  Future<ProductModel?> findByBarcode(String barcode) async {
    try {
      return await DatabaseHelper.instance.getProductByBarcode(barcode);
    } catch (e) {
      debugPrint('Error finding product by barcode: $e');
      return null;
    }
  }

  Future<bool> addProduct(ProductModel product) async {
    try {
      await DatabaseHelper.instance.insertProduct(product);
      await loadProducts();
      return true;
    } catch (e) {
      debugPrint('Error adding product: $e');
      return false;
    }
  }

  Future<bool> updateProduct(ProductModel product) async {
    try {
      await DatabaseHelper.instance.updateProduct(product);
      await loadProducts();
      return true;
    } catch (e) {
      debugPrint('Error updating product: $e');
      return false;
    }
  }

  Future<bool> deleteProduct(int id) async {
    try {
      await DatabaseHelper.instance.deleteProduct(id);
      await loadProducts();
      return true;
    } catch (e) {
      debugPrint('Error deleting product: $e');
      return false;
    }
  }
}
