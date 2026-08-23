import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/database/database_helper.dart';
import '../models/transaction_model.dart';
import '../models/transaction_item_model.dart';
import 'cart_provider.dart';

class TransactionProvider extends ChangeNotifier {
  List<TransactionModel> _transactions = [];
  bool _isLoading = false;
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedStatus;
  String _searchQuery = '';

  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String? get selectedStatus => _selectedStatus;
  String get searchQuery => _searchQuery;

  // Filtered Completed Transactions
  List<TransactionModel> get completedTransactions =>
      _transactions.where((t) => t.status == 'completed').toList();

  double get totalRevenue =>
      completedTransactions.fold(0.0, (sum, t) => sum + t.grandTotal);

  double get totalProfit =>
      completedTransactions.fold(0.0, (sum, t) => sum + t.totalProfit);

  int get totalTransactionCount => completedTransactions.length;

  Future<void> loadTransactions() async {
    _isLoading = true;
    notifyListeners();

    try {
      _transactions = await DatabaseHelper.instance.getTransactions(
        startDate: _startDate,
        endDate: _endDate,
        status: _selectedStatus,
        query: _searchQuery,
      );
    } catch (e) {
      debugPrint('Error loading transactions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setDateRange(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
    loadTransactions();
  }

  void setFilterStatus(String? status) {
    _selectedStatus = status;
    loadTransactions();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    loadTransactions();
  }

  Future<TransactionModel?> processCheckout(
    CartProvider cart, {
    String cashierName = 'Kasir Utama',
  }) async {
    if (cart.items.isEmpty) return null;

    try {
      final now = DateTime.now();
      final invoiceNumber = 'INV-${DateFormat('yyyyMMddHHmmss').format(now)}';

      final items = cart.items.map((cartItem) {
        return TransactionItemModel(
          productId: cartItem.product.id!,
          productName: cartItem.product.name,
          buyPrice: cartItem.product.buyPrice,
          sellPrice: cartItem.price,
          quantity: cartItem.quantity,
          subtotal: cartItem.subtotal,
        );
      }).toList();

      final newTransaction = TransactionModel(
        invoiceNumber: invoiceNumber,
        transactionDate: now.toIso8601String(),
        totalAmount: cart.subtotal,
        discountAmount: cart.discountAmount,
        taxAmount: cart.taxAmount,
        grandTotal: cart.grandTotal,
        payAmount: cart.payAmount,
        changeAmount: cart.changeAmount,
        paymentMethod: cart.paymentMethod,
        status: 'completed',
        cashierName: cashierName,
        notes: cart.notes,
        createdAt: now.toIso8601String(),
        items: items,
      );

      final savedTxn = await DatabaseHelper.instance.createTransaction(newTransaction);
      cart.clearCart();
      await loadTransactions();
      return savedTxn;
    } catch (e) {
      debugPrint('Error processing checkout: $e');
      return null;
    }
  }

  Future<bool> voidTransaction(int transactionId) async {
    try {
      final result = await DatabaseHelper.instance.voidTransaction(transactionId);
      if (result) {
        await loadTransactions();
      }
      return result;
    } catch (e) {
      debugPrint('Error voiding transaction: $e');
      return false;
    }
  }
}
