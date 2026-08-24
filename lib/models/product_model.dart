class ProductModel {
  final int? id;
  final String? firestoreId;
  final int? companyId;
  final int? storeId;
  final int? categoryId;
  final String? categoryName;
  final String barcode;
  final String name;
  final double buyPrice;
  final double sellPrice;
  final int stock;
  final int minStock;
  final String unit;
  final String? imageUrl;
  final String? localImagePath;
  final String createdAt;
  final String updatedAt;

  ProductModel({
    this.id,
    this.firestoreId,
    this.companyId,
    this.storeId,
    this.categoryId,
    this.categoryName,
    required this.barcode,
    required this.name,
    required this.buyPrice,
    required this.sellPrice,
    required this.stock,
    this.minStock = 5,
    this.unit = 'pcs',
    this.imageUrl,
    this.localImagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isLowStock => stock <= minStock;
  double get margin => sellPrice - buyPrice;
  double get marginPercent => sellPrice > 0 ? ((sellPrice - buyPrice) / sellPrice) * 100 : 0;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'firestore_id': firestoreId,
      'company_id': companyId,
      'store_id': storeId,
      'category_id': categoryId,
      'barcode': barcode,
      'name': name,
      'buy_price': buyPrice,
      'sell_price': sellPrice,
      'stock': stock,
      'min_stock': minStock,
      'unit': unit,
      'image_url': imageUrl,
      'local_image_path': localImagePath,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'] as int?,
      firestoreId: map['firestore_id'] as String?,
      companyId: map['company_id'] as int?,
      storeId: map['store_id'] as int?,
      categoryId: map['category_id'] as int?,
      categoryName: map['category_name'] as String?,
      barcode: map['barcode'] as String? ?? '',
      name: map['name'] as String,
      buyPrice: (map['buy_price'] as num).toDouble(),
      sellPrice: (map['sell_price'] as num).toDouble(),
      stock: map['stock'] as int,
      minStock: map['min_stock'] as int? ?? 5,
      unit: map['unit'] as String? ?? 'pcs',
      imageUrl: map['image_url'] as String?,
      localImagePath: map['local_image_path'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  ProductModel copyWith({
    int? id,
    String? firestoreId,
    int? companyId,
    int? storeId,
    int? categoryId,
    String? categoryName,
    String? barcode,
    String? name,
    double? buyPrice,
    double? sellPrice,
    int? stock,
    int? minStock,
    String? unit,
    String? imageUrl,
    String? localImagePath,
    String? createdAt,
    String? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      firestoreId: firestoreId ?? this.firestoreId,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      buyPrice: buyPrice ?? this.buyPrice,
      sellPrice: sellPrice ?? this.sellPrice,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      unit: unit ?? this.unit,
      imageUrl: imageUrl ?? this.imageUrl,
      localImagePath: localImagePath ?? this.localImagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
