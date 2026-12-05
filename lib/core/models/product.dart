/// Model untuk produk/barang
class Product {
  final String id;
  final String name;
  final String? code; // kode barang (barcode/QR)
  final String? categoryId;
  final String? categoryName;
  final double price;
  final int stock;
  final double discount; // dalam persen (0-100)
  final String? imagePath; // path ke image file
  final DateTime createdAt;
  final DateTime updatedAt;

  Product({
    required this.id,
    required this.name,
    this.code,
    this.categoryId,
    this.categoryName,
    required this.price,
    required this.stock,
    this.discount = 0,
    this.imagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  // Convert dari Map (SQLite)
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      code: map['code'] as String?,
      categoryId: map['category_id'] as String?,
      categoryName: map['category_name'] as String?,
      price: (map['price'] as num).toDouble(),
      stock: map['stock'] as int,
      discount: (map['discount'] as num?)?.toDouble() ?? 0,
      imagePath: map['image_path'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  // Convert ke Map (SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'category_id': categoryId,
      'category_name': categoryName,
      'price': price,
      'stock': stock,
      'discount': discount,
      'image_path': imagePath,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Hitung harga setelah diskon (dibulatkan ke Rupiah terdekat agar konsisten)
  double get finalPrice {
    return (price - (price * discount / 100)).roundToDouble();
  }

  // Cek apakah stok rendah (selaras dengan AppConstants.lowStockThreshold = 10)
  bool get isLowStock {
    return stock <= 10;
  }

  // Copy with (mendukung penghapusan eksplisit field nullable)
  Product copyWith({
    String? id,
    String? name,
    String? code,
    bool clearCode = false,
    String? categoryId,
    String? categoryName,
    bool clearCategory = false,
    double? price,
    int? stock,
    double? discount,
    String? imagePath,
    bool clearImagePath = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      code: clearCode ? null : (code ?? this.code),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      categoryName: clearCategory ? null : (categoryName ?? this.categoryName),
      price: price ?? this.price,
      stock: stock ?? this.stock,
      discount: discount ?? this.discount,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'Product{id: $id, name: $name, price: $price, stock: $stock}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Product && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
