import 'package:flutter/foundation.dart' hide Category;
import '../models/category.dart';
import '../models/product.dart';
import '../services/category_service.dart';
import '../services/product_service.dart';

/// Provider MVVM terpusat untuk Produk dan Kategori
/// Memastikan seluruh layar (Kasir, Produk, Dashboard) otomatis tersinkronisasi saat stok/produk berubah
class InventoryProvider with ChangeNotifier {
  final ProductService _productService;
  final CategoryService _categoryService;

  InventoryProvider({
    ProductService? productService,
    CategoryService? categoryService,
  })  : _productService = productService ?? ProductService(),
        _categoryService = categoryService ?? CategoryService();

  List<Product> _products = [];
  List<Category> _categories = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;

  List<Product> get products => _products;
  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get error => _error;

  /// Muat ulang seluruh produk dan kategori secara paralel
  Future<void> loadAll({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final results = await Future.wait([
        _productService.getAllProducts(),
        _categoryService.getAllCategories(),
      ]);
      _products = results[0] as List<Product>;
      _categories = results[1] as List<Category>;
      _hasLoaded = true;
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Cari produk berdasarkan kode/barcode
  Future<Product?> findByCode(String code) async {
    return _productService.getProductByCode(code);
  }

  /// Tambah kategori baru
  Future<Category> createCategory(String name) async {
    final created = await _categoryService.createCategory(name);
    await loadAll(silent: true);
    return created;
  }

  /// Ubah nama kategori sekaligus menyinkronkan products.category_name secara atomik
  Future<void> updateCategory(Category category) async {
    await _categoryService.updateCategory(category);
    await loadAll(silent: true);
  }

  /// Hapus kategori dan lepaskan referensi di tabel products
  Future<void> deleteCategory(String categoryId) async {
    await _categoryService.deleteCategory(categoryId);
    await loadAll(silent: true);
  }

  /// Hapus produk
  Future<void> deleteProduct(String productId) async {
    await _productService.deleteProduct(productId);
    await loadAll(silent: true);
  }

  /// Tambah produk baru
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
    final product = await _productService.createProduct(
      name: name,
      code: code,
      categoryId: categoryId,
      categoryName: categoryName,
      price: price,
      stock: stock,
      discount: discount,
      imagePath: imagePath,
    );
    await loadAll(silent: true);
    return product;
  }

  /// Perbarui produk yang sudah ada
  Future<void> updateProduct(Product product) async {
    await _productService.updateProduct(product);
    await loadAll(silent: true);
  }
}
