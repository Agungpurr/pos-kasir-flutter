class DraftOrderItemModel {
  final int productId;
  final String productName;
  final double sellPrice;
  final int quantity;
  final double subtotal;

  DraftOrderItemModel({
    required this.productId,
    required this.productName,
    required this.sellPrice,
    required this.quantity,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'product_id': productId,
      'product_name': productName,
      'sell_price': sellPrice,
      'quantity': quantity,
      'subtotal': subtotal,
    };
  }

  factory DraftOrderItemModel.fromMap(Map<String, dynamic> map) {
    return DraftOrderItemModel(
      productId: map['product_id'] is int ? map['product_id'] : 0,
      productName: map['product_name'] ?? '',
      sellPrice: (map['sell_price'] as num).toDouble(),
      quantity: map['quantity'] is int ? map['quantity'] : 1,
      subtotal: (map['subtotal'] as num).toDouble(),
    );
  }
}

class DraftOrderModel {
  final int? id;
  final String? firestoreId;
  final String orderNumber;
  final int storeId;
  final String customerName;
  final String? tableNumber;
  final double totalAmount;
  final String status; // 'pending', 'paid', 'cancelled'
  final String createdAt;
  final List<DraftOrderItemModel> items;

  DraftOrderModel({
    this.id,
    this.firestoreId,
    required this.orderNumber,
    required this.storeId,
    this.customerName = 'Pembeli Self-Service',
    this.tableNumber,
    required this.totalAmount,
    this.status = 'pending',
    required this.createdAt,
    required this.items,
  });

  bool get isPending => status == 'pending';

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'firestore_id': firestoreId,
      'order_number': orderNumber,
      'store_id': storeId,
      'customer_name': customerName,
      'table_number': tableNumber,
      'total_amount': totalAmount,
      'status': status,
      'created_at': createdAt,
    };
  }

  factory DraftOrderModel.fromMap(Map<String, dynamic> map, {List<DraftOrderItemModel> items = const []}) {
    return DraftOrderModel(
      id: map['id'] as int?,
      firestoreId: map['firestore_id'] as String?,
      orderNumber: map['order_number'] as String? ?? '',
      storeId: map['store_id'] is int ? map['store_id'] : 1,
      customerName: map['customer_name'] as String? ?? 'Pembeli Self-Service',
      tableNumber: map['table_number'] as String?,
      totalAmount: (map['total_amount'] as num).toDouble(),
      status: map['status'] as String? ?? 'pending',
      createdAt: map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      items: items,
    );
  }
}
