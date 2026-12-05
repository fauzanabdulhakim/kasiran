import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/category.dart';
import '../utils/text_formatter.dart';

/// Service untuk mengelola kategori
class CategoryService {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final Uuid _uuid = const Uuid();

  // Create Category
  Future<Category> createCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong');
    }

    final db = await _dbHelper.database;
    final formattedName = TextFormatter.capitalizeWords(trimmed);

    final category = Category(
      id: _uuid.v4(),
      name: formattedName,
      createdAt: DateTime.now(),
    );

    try {
      await db.insert('categories', category.toMap());
      return category;
    } catch (e) {
      if (e.toString().contains('UNIQUE')) {
        throw Exception('Kategori "$formattedName" sudah ada');
      }
      rethrow;
    }
  }

  // Get All Categories
  Future<List<Category>> getAllCategories() async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'categories',
      orderBy: 'name ASC',
    );

    return maps.map((map) => Category.fromMap(map)).toList();
  }

  // Get Category by ID
  Future<Category?> getCategoryById(String id) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Category.fromMap(maps.first);
  }

  // Update Category sekaligus sinkronkan nama kategori terdenormalisasi pada tabel products
  Future<int> updateCategory(Category category) async {
    final trimmed = category.name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong');
    }

    final db = await _dbHelper.database;
    final formattedName = TextFormatter.capitalizeWords(trimmed);
    final updatedCategory = category.copyWith(name: formattedName);

    try {
      return await db.transaction((txn) async {
        final count = await txn.update(
          'categories',
          updatedCategory.toMap(),
          where: 'id = ?',
          whereArgs: [updatedCategory.id],
        );

        await txn.update(
          'products',
          {
            'category_name': formattedName,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'category_id = ?',
          whereArgs: [updatedCategory.id],
        );

        return count;
      });
    } catch (e) {
      if (e.toString().contains('UNIQUE')) {
        throw Exception('Kategori "$formattedName" sudah ada');
      }
      rethrow;
    }
  }

  // Delete Category
  Future<int> deleteCategory(String id) async {
    final db = await _dbHelper.database;

    // Set products' category_id to null before deleting
    await db.update(
      'products',
      {'category_id': null, 'category_name': null},
      where: 'category_id = ?',
      whereArgs: [id],
    );

    return await db.delete(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Create Multiple Categories (untuk setup awal)
  Future<void> createMultipleCategories(List<String> categoryNames) async {
    for (final name in categoryNames) {
      try {
        await createCategory(name);
      } catch (e) {
        // Skip if category already exists
        continue;
      }
    }
  }
}
