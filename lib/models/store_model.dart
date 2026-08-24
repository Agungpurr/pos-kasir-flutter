class StoreModel {
  final int? id;
  final String? firestoreId;
  final int companyId;
  final String code;
  final String name;
  final String? address;
  final String? phone;
  final int maxCashiers;
  final String createdAt;
  final String updatedAt;

  StoreModel({
    this.id,
    this.firestoreId,
    required this.companyId,
    required this.code,
    required this.name,
    this.address,
    this.phone,
    this.maxCashiers = 3,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'firestore_id': firestoreId,
      'company_id': companyId,
      'code': code,
      'name': name,
      'address': address,
      'phone': phone,
      'max_cashiers': maxCashiers,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory StoreModel.fromMap(Map<String, dynamic> map) {
    return StoreModel(
      id: map['id'] is int ? map['id'] : null,
      firestoreId: map['firestore_id'] as String?,
      companyId: map['company_id'] is int ? map['company_id'] : 0,
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      address: map['address'] as String?,
      phone: map['phone'] as String?,
      maxCashiers: map['max_cashiers'] is int ? map['max_cashiers'] : 3,
      createdAt: map['created_at'] ?? DateTime.now().toIso8601String(),
      updatedAt: map['updated_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  StoreModel copyWith({
    int? id,
    String? firestoreId,
    int? companyId,
    String? code,
    String? name,
    String? address,
    String? phone,
    int? maxCashiers,
    String? createdAt,
    String? updatedAt,
  }) {
    return StoreModel(
      id: id ?? this.id,
      firestoreId: firestoreId ?? this.firestoreId,
      companyId: companyId ?? this.companyId,
      code: code ?? this.code,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      maxCashiers: maxCashiers ?? this.maxCashiers,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
