class StoreSettingModel {
  final int id;
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String receiptFooter;
  final String adminPin;
  final String createdAt;

  StoreSettingModel({
    this.id = 1,
    required this.storeName,
    required this.storeAddress,
    required this.storePhone,
    required this.receiptFooter,
    this.adminPin = '123456',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'store_name': storeName,
      'store_address': storeAddress,
      'store_phone': storePhone,
      'receipt_footer': receiptFooter,
      'admin_pin': adminPin,
      'created_at': createdAt,
    };
  }

  factory StoreSettingModel.fromMap(Map<String, dynamic> map) {
    return StoreSettingModel(
      id: map['id'] as int? ?? 1,
      storeName: map['store_name'] as String? ?? 'Toko Saya',
      storeAddress: map['store_address'] as String? ?? '',
      storePhone: map['store_phone'] as String? ?? '',
      receiptFooter: map['receipt_footer'] as String? ?? 'Terima kasih atas kunjungan Anda!',
      adminPin: map['admin_pin'] as String? ?? '123456',
      createdAt: map['created_at'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  StoreSettingModel copyWith({
    String? storeName,
    String? storeAddress,
    String? storePhone,
    String? receiptFooter,
    String? adminPin,
    String? createdAt,
  }) {
    return StoreSettingModel(
      id: id,
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      storePhone: storePhone ?? this.storePhone,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      adminPin: adminPin ?? this.adminPin,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
