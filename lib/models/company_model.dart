class CompanyModel {
  final int? id;
  final String? firestoreId;
  final String code;
  final String name;
  final String? ownerName;
  final String createdAt;

  CompanyModel({
    this.id,
    this.firestoreId,
    required this.code,
    required this.name,
    this.ownerName,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'firestore_id': firestoreId,
      'code': code,
      'name': name,
      'owner_name': ownerName,
      'created_at': createdAt,
    };
  }

  factory CompanyModel.fromMap(Map<String, dynamic> map) {
    return CompanyModel(
      id: map['id'] is int ? map['id'] : null,
      firestoreId: map['firestore_id'] as String?,
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      ownerName: map['owner_name'] as String?,
      createdAt: map['created_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  CompanyModel copyWith({
    int? id,
    String? firestoreId,
    String? code,
    String? name,
    String? ownerName,
    String? createdAt,
  }) {
    return CompanyModel(
      id: id ?? this.id,
      firestoreId: firestoreId ?? this.firestoreId,
      code: code ?? this.code,
      name: name ?? this.name,
      ownerName: ownerName ?? this.ownerName,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
