import 'package:flutter/material.dart';
import '../models/cart_item_model.dart';
import '../models/product_model.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItemModel> _items = [];
  double _discountAmount = 0.0;
  double _taxPercent = 0.0; // PPN misal 11% atau 0%
  String _paymentMethod = 'cash';
  double _payAmount = 0.0;
  String? _notes;

  List<CartItemModel> get items => List.unmodifiable(_items);
  double get discountAmount => _discountAmount;
  double get taxPercent => _taxPercent;
  String get paymentMethod => _paymentMethod;
  double get payAmount => _payAmount;
  String? get notes => _notes;

  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => _items.fold(0.0, (sum, item) => sum + item.subtotal);

  double get taxAmount => (subtotal - _discountAmount) * (_taxPercent / 100);

  double get grandTotal {
    final total = (subtotal - _discountAmount) + taxAmount;
    return total < 0 ? 0.0 : total;
  }

  double get changeAmount {
    final change = _payAmount - grandTotal;
    return change > 0 ? change : 0.0;
  }

  bool get isPayEnough => _payAmount >= grandTotal;

  void addToCart(ProductModel product, {int qty = 1}) {
    final existingIndex = _items.indexWhere((item) => item.product.id == product.id);

    if (existingIndex >= 0) {
      final currentQty = _items[existingIndex].quantity;
      if (currentQty + qty <= product.stock) {
        _items[existingIndex].quantity += qty;
      }
    } else {
      if (product.stock >= qty) {
        _items.add(CartItemModel(product: product, quantity: qty));
      }
    }
    notifyListeners();
  }

  void updateQuantity(int productId, int newQty) {
    final index = _items.indexWhere((item) => item.product.id == productId);
    if (index >= 0) {
      if (newQty <= 0) {
        _items.removeAt(index);
      } else if (newQty <= _items[index].product.stock) {
        _items[index].quantity = newQty;
      }
      notifyListeners();
    }
  }

  void removeFromCart(int productId) {
    _items.removeWhere((item) => item.product.id == productId);
    notifyListeners();
  }

  void setDiscountAmount(double amount) {
    _discountAmount = amount < 0 ? 0 : amount;
    notifyListeners();
  }

  void setTaxPercent(double percent) {
    _taxPercent = percent < 0 ? 0 : percent;
    notifyListeners();
  }

  void setPaymentMethod(String method) {
    _paymentMethod = method;
    notifyListeners();
  }

  void setPayAmount(double amount) {
    _payAmount = amount < 0 ? 0 : amount;
    notifyListeners();
  }

  void setNotes(String? text) {
    _notes = text;
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _discountAmount = 0.0;
    _taxPercent = 0.0;
    _paymentMethod = 'cash';
    _payAmount = 0.0;
    _notes = null;
    notifyListeners();
  }
}
