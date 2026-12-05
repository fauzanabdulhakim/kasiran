import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/product.dart';
import '../utils/text_formatter.dart';

/// Service untuk mengelola produk
class ProductService {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final Uuid _uuid = const Uuid();

  // Create Product
  Future<Product> createProduct({
    required String name,
    String? code,
    String? categoryId,
    String? categoryName,
    required double price,
    required int stock,
    double discount = 0,
    String? imagePath,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();

    final sanitizedCode = (code != null && code.trim().isNotEmpty) ? code.trim() : null;

    final product = Product(
      id: _uuid.v4(),
      name: TextFormatter.capitalizeWords(name),
      code: sanitizedCode,
      categoryId: categoryId,
      categoryName: categoryName != null ? TextFormatter.capitalizeWords(categoryName) : null,
      price: price,
      stock: stock,
      discount: discount,
      imagePath: imagePath,
      createdAt: now,
      updatedAt: now,
    );

    try {
      await db.insert('products', product.toMap());
      return product;
    } catch (e) {
      if (e.toString().contains('UNIQUE')) {
        throw Exception('Kode barang "$sanitizedCode" sudah digunakan produk lain');
      }
      rethrow;
    }
  }

  // Get Product by Code (barcode/QR)
  Future<Product?> getProductByCode(String code) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'code = ?',
      whereArgs: [code],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  // Get All Products
  Future<List<Product>> getAllProducts({
    String? categoryId,
    String? searchQuery,
    int? limit,
    int? offset,
  }) async {
    final db = await _dbHelper.database;
    
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (categoryId != null) {
      whereClause = 'category_id = ?';
      whereArgs.add(categoryId);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      if (whereClause.isNotEmpty) {
        whereClause += ' AND ';
      }
      whereClause += '(name LIKE ? OR code LIKE ?)';
      whereArgs.addAll(['%$searchQuery%', '%$searchQuery%']);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: whereClause.isNotEmpty ? whereClause : null,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'name ASC',
      limit: limit,
      offset: offset,
    );

    return maps.map((map) => Product.fromMap(map)).toList();
  }

  // Get Product by ID
  Future<Product?> getProductById(String id) async {
    final db = await _dbHelper.database;
    
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  // Update Product
  Future<int> updateProduct(Product product) async {
    final db = await _dbHelper.database;
    
    final updatedProduct = product.copyWith(
      name: TextFormatter.capitalizeWords(product.name),
      categoryName: product.categoryName != null ? TextFormatter.capitalizeWords(product.categoryName!) : null,
      updatedAt: DateTime.now(),
    );

    final map = updatedProduct.toMap();
    // kosong -> null agar unik index tidak bentrok dan bisa clear kode
    if ((map['code'] as String?)?.trim().isEmpty ?? true) {
      map['code'] = null;
    }

    try {
      return await db.update(
        'products',
        map,
        where: 'id = ?',
        whereArgs: [product.id],
      );
    } catch (e) {
      if (e.toString().contains('UNIQUE')) {
        throw Exception(
          'Kode barang "${map['code']}" sudah digunakan produk lain',
        );
      }
      rethrow;
    }
  }

  // Delete Product
  Future<int> deleteProduct(String id) async {
    final db = await _dbHelper.database;
    
    return await db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Update Stock
  Future<int> updateStock(String productId, int newStock) async {
    final db = await _dbHelper.database;
    
    return await db.update(
      'products',
      {
        'stock': newStock,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  // Reduce Stock (untuk transaksi)
  Future<int> reduceStock(String productId, int quantity) async {
    // Get current stock
    final product = await getProductById(productId);
    if (product == null) return 0;

    final newStock = product.stock - quantity;
    if (newStock < 0) {
      throw Exception('Stok tidak mencukupi');
    }

    return await updateStock(productId, newStock);
  }

  // Get Low Stock Products
  Future<List<Product>> getLowStockProducts({int threshold = 10}) async {
    final db = await _dbHelper.database;
    
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'stock <= ?',
      whereArgs: [threshold],
      orderBy: 'stock ASC',
    );

    return maps.map((map) => Product.fromMap(map)).toList();
  }

  // Get Products Count
  Future<int> getProductsCount({String? categoryId}) async {
    final db = await _dbHelper.database;
    
    String? whereClause;
    List<dynamic>? whereArgs;

    if (categoryId != null) {
      whereClause = 'category_id = ?';
      whereArgs = [categoryId];
    }

    final result = await db.query(
      'products',
      columns: ['COUNT(*) as count'],
      where: whereClause,
      whereArgs: whereArgs,
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Search Products
  Future<List<Product>> searchProducts(String query) async {
    return await getAllProducts(searchQuery: query);
  }
}
