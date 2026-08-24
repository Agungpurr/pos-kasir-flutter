import 'transaction_item_model.dart';

class TransactionModel {
  final int? id;
  final String? firestoreId;
  final int? companyId;
  final int? storeId;
  final int? cashierUserId;
  final String invoiceNumber;
  final String transactionDate;
  final double totalAmount;
  final double discountAmount;
  final double taxAmount;
  final double grandTotal;
  final double payAmount;
  final double changeAmount;
  final String paymentMethod; // 'cash', 'qris', 'payment_gateway'
  final String? paymentChannel; // 'gopay', 'ovo', 'dana', 'shopeepay', 'bca_va', 'cash'
  final String? paymentGatewayRef;
  final String status; // 'completed', 'pending', 'void'
  final String syncStatus; // 'synced' or 'pending_sync'
  final String cashierName;
  final int? cashierNumber; // 1, 2, or 3
  final String? notes;
  final String createdAt;
  final List<TransactionItemModel> items;

  TransactionModel({
    this.id,
    this.firestoreId,
    this.companyId,
    this.storeId,
    this.cashierUserId,
    required this.invoiceNumber,
    required this.transactionDate,
    required this.totalAmount,
    this.discountAmount = 0.0,
    this.taxAmount = 0.0,
    required this.grandTotal,
    required this.payAmount,
    required this.changeAmount,
    required this.paymentMethod,
    this.paymentChannel,
    this.paymentGatewayRef,
    this.status = 'completed',
    this.syncStatus = 'synced',
    this.cashierName = 'Kasir Utama',
    this.cashierNumber,
    this.notes,
    required this.createdAt,
    this.items = const [],
  });

  bool get isVoid => status == 'void';
  bool get isPendingSync => syncStatus == 'pending_sync';

  double get totalProfit {
    return items.fold(0.0, (sum, item) => sum + item.profit);
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'firestore_id': firestoreId,
      'company_id': companyId,
      'store_id': storeId,
      'cashier_user_id': cashierUserId,
      'invoice_number': invoiceNumber,
      'transaction_date': transactionDate,
      'total_amount': totalAmount,
      'discount_amount': discountAmount,
      'tax_amount': taxAmount,
      'grand_total': grandTotal,
      'pay_amount': payAmount,
      'change_amount': changeAmount,
      'payment_method': paymentMethod,
      'payment_channel': paymentChannel,
      'payment_gateway_ref': paymentGatewayRef,
      'status': status,
      'sync_status': syncStatus,
      'cashier_name': cashierName,
      'cashier_number': cashierNumber,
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
      firestoreId: map['firestore_id'] as String?,
      companyId: map['company_id'] as int?,
      storeId: map['store_id'] as int?,
      cashierUserId: map['cashier_user_id'] as int?,
      invoiceNumber: map['invoice_number'] as String,
      transactionDate: map['transaction_date'] as String,
      totalAmount: (map['total_amount'] as num).toDouble(),
      discountAmount: (map['discount_amount'] as num).toDouble(),
      taxAmount: (map['tax_amount'] as num).toDouble(),
      grandTotal: (map['grand_total'] as num).toDouble(),
      payAmount: (map['pay_amount'] as num).toDouble(),
      changeAmount: (map['change_amount'] as num).toDouble(),
      paymentMethod: map['payment_method'] as String,
      paymentChannel: map['payment_channel'] as String?,
      paymentGatewayRef: map['payment_gateway_ref'] as String?,
      status: map['status'] as String? ?? 'completed',
      syncStatus: map['sync_status'] as String? ?? 'synced',
      cashierName: map['cashier_name'] as String? ?? 'Kasir Utama',
      cashierNumber: map['cashier_number'] as int?,
      notes: map['notes'] as String?,
      createdAt: map['created_at'] as String,
      items: items,
    );
  }

  TransactionModel copyWith({
    int? id,
    String? firestoreId,
    int? companyId,
    int? storeId,
    int? cashierUserId,
    String? invoiceNumber,
    String? transactionDate,
    double? totalAmount,
    double? discountAmount,
    double? taxAmount,
    double? grandTotal,
    double? payAmount,
    double? changeAmount,
    String? paymentMethod,
    String? paymentChannel,
    String? paymentGatewayRef,
    String? status,
    String? syncStatus,
    String? cashierName,
    int? cashierNumber,
    String? notes,
    String? createdAt,
    List<TransactionItemModel>? items,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      firestoreId: firestoreId ?? this.firestoreId,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      cashierUserId: cashierUserId ?? this.cashierUserId,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      transactionDate: transactionDate ?? this.transactionDate,
      totalAmount: totalAmount ?? this.totalAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      taxAmount: taxAmount ?? this.taxAmount,
      grandTotal: grandTotal ?? this.grandTotal,
      payAmount: payAmount ?? this.payAmount,
      changeAmount: changeAmount ?? this.changeAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentChannel: paymentChannel ?? this.paymentChannel,
      paymentGatewayRef: paymentGatewayRef ?? this.paymentGatewayRef,
      status: status ?? this.status,
      syncStatus: syncStatus ?? this.syncStatus,
      cashierName: cashierName ?? this.cashierName,
      cashierNumber: cashierNumber ?? this.cashierNumber,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
    );
  }
}
