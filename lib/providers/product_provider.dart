import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../core/services/firebase_service.dart';
import '../models/product_model.dart';

class ProductProvider extends ChangeNotifier {
  List<ProductModel> _products = [];
  bool _isLoading = false;
  String _searchQuery = '';
  int? _selectedCategoryId;
  int? _activeStoreId;

  List<ProductModel> get products => _products;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  int? get selectedCategoryId => _selectedCategoryId;
  int? get activeStoreId => _activeStoreId;

  List<ProductModel> get lowStockProducts =>
      _products.where((p) => p.isLowStock).toList();

  Future<void> loadProducts({int? storeId}) async {
    if (storeId != null) {
      _activeStoreId = storeId;
    }
    _isLoading = true;
    notifyListeners();

    try {
      _products = await DatabaseHelper.instance.getProducts(
        query: _searchQuery,
        categoryId: _selectedCategoryId,
        storeId: _activeStoreId,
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
      final productWithStore = product.copyWith(storeId: product.storeId ?? _activeStoreId);
      final insertedProduct = await DatabaseHelper.instance.insertProduct(productWithStore);

      // Attempt background cloud sync if online
      try {
        final docId = await FirebaseService.instance.syncProductToCloud(insertedProduct);
        if (insertedProduct.id != null) {
          final updatedProduct = insertedProduct.copyWith(firestoreId: docId);
          await DatabaseHelper.instance.updateProduct(updatedProduct);
        }
      } catch (e) {
        debugPrint('Firestore background product sync error (offline fallback): $e');
      }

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

      // Attempt background cloud sync if online
      try {
        await FirebaseService.instance.syncProductToCloud(product);
      } catch (e) {
        debugPrint('Firestore background product update error: $e');
      }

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

  Future<bool> deleteAllProducts() async {
    try {
      await DatabaseHelper.instance.deleteAllProducts();
      await loadProducts();
      return true;
    } catch (e) {
      debugPrint('Error deleting all products: $e');
      return false;
    }
  }
}
