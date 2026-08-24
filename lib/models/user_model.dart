class UserModel {
  final int? id;
  final String? firestoreId;
  final int? companyId;
  final int? storeId;
  final String name;
  final String username;
  final String? email;
  final String? photoUrl;
  final String pinHash;
  final String role; // 'admin', 'kasir', 'user'
  final int? cashierNumber; // 1, 2, or 3 (if role == 'kasir')
  final bool isActive;
  final String createdAt;
  final String? updatedAt;

  UserModel({
    this.id,
    this.firestoreId,
    this.companyId,
    this.storeId,
    required this.name,
    required this.username,
    this.email,
    this.photoUrl,
    required this.pinHash,
    required this.role,
    this.cashierNumber,
    this.isActive = true,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'firestore_id': firestoreId,
      'company_id': companyId,
      'store_id': storeId,
      'name': name,
      'username': username,
      'email': email,
      'photo_url': photoUrl,
      'pin_hash': pinHash,
      'role': role,
      'cashier_number': cashierNumber,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt ?? createdAt,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      firestoreId: map['firestore_id'] as String?,
      companyId: map['company_id'] as int?,
      storeId: map['store_id'] as int?,
      name: map['name'] as String? ?? '',
      username: map['username'] as String? ?? '',
      email: map['email'] as String?,
      photoUrl: map['photo_url'] as String?,
      pinHash: map['pin_hash'] as String? ?? '',
      role: map['role'] as String? ?? 'kasir',
      cashierNumber: map['cashier_number'] as int?,
      isActive: (map['is_active'] is int) ? (map['is_active'] == 1) : (map['is_active'] ?? true),
      createdAt: map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      updatedAt: map['updated_at'] as String?,
    );
  }

  UserModel copyWith({
    int? id,
    String? firestoreId,
    int? companyId,
    int? storeId,
    String? name,
    String? username,
    String? email,
    String? photoUrl,
    String? pinHash,
    String? role,
    int? cashierNumber,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      firestoreId: firestoreId ?? this.firestoreId,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      username: username ?? this.username,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      pinHash: pinHash ?? this.pinHash,
      role: role ?? this.role,
      cashierNumber: cashierNumber ?? this.cashierNumber,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
