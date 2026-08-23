import 'transaction_item_model.dart';

class TransactionModel {
  final int? id;
  final String invoiceNumber;
  final String transactionDate;
  final double totalAmount;
  final double discountAmount;
  final double taxAmount;
  final double grandTotal;
  final double payAmount;
  final double changeAmount;
  final String paymentMethod; // 'cash', 'qris', 'transfer'
  final String status; // 'completed', 'void'
  final String cashierName;
  final String? notes;
  final String createdAt;
  final List<TransactionItemModel> items;

  TransactionModel({
    this.id,
    required this.invoiceNumber,
    required this.transactionDate,
    required this.totalAmount,
    this.discountAmount = 0.0,
    this.taxAmount = 0.0,
    required this.grandTotal,
    required this.payAmount,
    required this.changeAmount,
    required this.paymentMethod,
    this.status = 'completed',
    this.cashierName = 'Kasir Utama',
    this.notes,
    required this.createdAt,
    this.items = const [],
  });

  bool get isVoid => status == 'void';

  double get totalProfit {
    return items.fold(0.0, (sum, item) => sum + item.profit);
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'invoice_number': invoiceNumber,
      'transaction_date': transactionDate,
      'total_amount': totalAmount,
      'discount_amount': discountAmount,
      'tax_amount': taxAmount,
      'grand_total': grandTotal,
      'pay_amount': payAmount,
      'change_amount': changeAmount,
      'payment_method': paymentMethod,
      'status': status,
      'cashier_name': cashierName,
      'notes': notes,
      'created_at': createdAt,
    };
  }

  factory TransactionModel.fromMap(
    Map<String, dynamic> map, {
    List<TransactionItemModel> items = const [],
  }) {
    return TransactionModel(
      id: map['id'] as int?,
      invoiceNumber: map['invoice_number'] as String,
      transactionDate: map['transaction_date'] as String,
      totalAmount: (map['total_amount'] as num).toDouble(),
      discountAmount: (map['discount_amount'] as num).toDouble(),
      taxAmount: (map['tax_amount'] as num).toDouble(),
      grandTotal: (map['grand_total'] as num).toDouble(),
      payAmount: (map['pay_amount'] as num).toDouble(),
      changeAmount: (map['change_amount'] as num).toDouble(),
      paymentMethod: map['payment_method'] as String,
      status: map['status'] as String? ?? 'completed',
      cashierName: map['cashier_name'] as String? ?? 'Kasir Utama',
      notes: map['notes'] as String?,
      createdAt: map['created_at'] as String,
      items: items,
    );
  }

  TransactionModel copyWith({
    int? id,
    String? invoiceNumber,
    String? transactionDate,
    double? totalAmount,
    double? discountAmount,
    double? taxAmount,
    double? grandTotal,
    double? payAmount,
    double? changeAmount,
    String? paymentMethod,
    String? status,
    String? cashierName,
    String? notes,
    String? createdAt,
    List<TransactionItemModel>? items,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      transactionDate: transactionDate ?? this.transactionDate,
      totalAmount: totalAmount ?? this.totalAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      taxAmount: taxAmount ?? this.taxAmount,
      grandTotal: grandTotal ?? this.grandTotal,
      payAmount: payAmount ?? this.payAmount,
      changeAmount: changeAmount ?? this.changeAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      cashierName: cashierName ?? this.cashierName,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
    );
  }
}
