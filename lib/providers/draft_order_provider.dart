import 'package:flutter/material.dart';
import '../models/draft_order_model.dart';
import '../models/product_model.dart';
import 'cart_provider.dart';

class DraftOrderProvider with ChangeNotifier {
  final List<DraftOrderModel> _draftOrders = [];
  bool _isLoading = false;
  String? _newOrderAlertMessage;

  List<DraftOrderModel> get draftOrders => _draftOrders;
  List<DraftOrderModel> get pendingOrders => _draftOrders.where((o) => o.isPending).toList();
  
  List<DraftOrderModel> getPendingOrdersForStore(int? storeId) {
    if (storeId == null) return [];
    return _draftOrders.where((o) => o.isPending && o.storeId == storeId).toList();
  }

  bool get isLoading => _isLoading;
  String? get newOrderAlertMessage => _newOrderAlertMessage;

  void clearAlert() {
    _newOrderAlertMessage = null;
    notifyListeners();
  }

  Future<DraftOrderModel> submitCustomerOrder({
    required int storeId,
    required List<DraftOrderItemModel> items,
    required double totalAmount,
    String? customerName,
    String? tableNumber,
  }) async {
    _isLoading = true;
    notifyListeners();

    final now = DateTime.now();
    final orderNum = 'ORD-${now.millisecondsSinceEpoch.toString().substring(7)}';

    final newOrder = DraftOrderModel(
      orderNumber: orderNum,
      storeId: storeId,
      customerName: customerName ?? 'Pembeli Self-Service',
      tableNumber: tableNumber,
      totalAmount: totalAmount,
      status: 'pending',
      createdAt: now.toIso8601String(),
      items: items,
    );

    _draftOrders.insert(0, newOrder);
    _newOrderAlertMessage = '🔔 Pesanan Baru Masuk! #${newOrder.orderNumber}';
    _isLoading = false;
    notifyListeners();

    return newOrder;
  }

  Future<bool> importDraftToCart(
    DraftOrderModel draftOrder,
    CartProvider cartProvider,
    List<ProductModel> availableProducts,
  ) async {
    try {
      cartProvider.clearCart();

      for (var item in draftOrder.items) {
        final product = availableProducts.firstWhere(
          (p) => p.id == item.productId,
          orElse: () => ProductModel(
            id: item.productId,
            name: item.productName,
            barcode: '',
            buyPrice: item.sellPrice * 0.7,
            sellPrice: item.sellPrice,
            stock: 99,
            createdAt: DateTime.now().toIso8601String(),
            updatedAt: DateTime.now().toIso8601String(),
          ),
        );

        cartProvider.addToCart(product, qty: item.quantity);
      }

      // Mark order as processed
      final index = _draftOrders.indexWhere((o) => o.orderNumber == draftOrder.orderNumber);
      if (index != -1) {
        _draftOrders[index] = DraftOrderModel(
          id: _draftOrders[index].id,
          firestoreId: _draftOrders[index].firestoreId,
          orderNumber: _draftOrders[index].orderNumber,
          storeId: _draftOrders[index].storeId,
          customerName: _draftOrders[index].customerName,
          tableNumber: _draftOrders[index].tableNumber,
          totalAmount: _draftOrders[index].totalAmount,
          status: 'paid',
          createdAt: _draftOrders[index].createdAt,
          items: _draftOrders[index].items,
        );
      }

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error importing draft order to cart: $e');
      return false;
    }
  }
}
