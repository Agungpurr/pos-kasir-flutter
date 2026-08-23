class CategoryModel {
  final int? id;
  final String name;
  final String iconName;
  final String createdAt;

  CategoryModel({
    this.id,
    required this.name,
    this.iconName = 'category',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'icon_name': iconName,
      'created_at': createdAt,
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      iconName: map['icon_name'] as String? ?? 'category',
      createdAt: map['created_at'] as String,
    );
  }

  CategoryModel copyWith({
    int? id,
    String? name,
    String? iconName,
    String? createdAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
