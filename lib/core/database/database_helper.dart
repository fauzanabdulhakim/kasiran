import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../constants/app_constants.dart';

/// Helper untuk mengelola database SQLite
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;
  static Future<Database>? _initFuture;
  static Future<Database> Function()? _initDatabaseOverrideForTest;

  factory DatabaseHelper() {
    return _instance;
  }

  static DatabaseHelper get instance => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    // Single-flight guard agar pemanggilan paralel tidak membuka koneksi SQLite ganda
    _initFuture ??= (_initDatabaseOverrideForTest ?? _initDatabase)().then((db) {
      _database = db;
      return db;
    }).catchError((Object error, StackTrace stackTrace) {
      // Reset future saat inisialisasi gagal agar percobaan berikutnya dapat berjalan
      _initFuture = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
    return _initFuture!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    return await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Aktifkan penegakan Foreign Key SQLite pada setiap koneksi dibuka
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Suntikkan database in-memory untuk keperluan pengujian otomatis (TDD)
  static Future<void> useTestDatabase(Database db) async {
    _database = db;
    _initFuture = null;
  }

  /// Suntikkan loader database khusus pengujian paralel (TDD)
  @visibleForTesting
  static void setInitDatabaseOverrideForTest(Future<Database> Function()? loader) {
    _initDatabaseOverrideForTest = loader;
  }

  /// Reset referensi database setelah pengujian selesai
  static void resetTestDatabase() {
    _database = null;
    _initFuture = null;
    _initDatabaseOverrideForTest = null;
  }

  /// Buat seluruh skema tabel (dapat dipanggil ulang pada database pengujian)
  Future<void> createSchemaForTest(Database db) async {
    await _onConfigure(db);
    await _onCreate(db, AppConstants.dbVersion);
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabel Categories
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL
      )
    ''');

    // Tabel Products
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        code TEXT,
        category_id TEXT,
        category_name TEXT,
        price REAL NOT NULL CHECK(price >= 0),
        stock INTEGER NOT NULL CHECK(stock >= 0),
        discount REAL DEFAULT 0 CHECK(discount >= 0 AND discount <= 100),
        image_path TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
      )
    ''');

    // Tabel Customers (mendukung potongan khusus member: persen atau nominal tetap)
    await db.execute('''
      CREATE TABLE customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        email TEXT,
        discount_type TEXT DEFAULT 'percent',
        discount_value REAL DEFAULT 0 CHECK(discount_value >= 0),
        total_transactions INTEGER DEFAULT 0,
        total_spent REAL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Tabel Transactions
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        transaction_id TEXT UNIQUE NOT NULL,
        subtotal REAL NOT NULL,
        discount REAL DEFAULT 0,
        total REAL NOT NULL,
        payment_amount REAL NOT NULL,
        change_amount REAL NOT NULL,
        customer_id TEXT,
        customer_name TEXT,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE SET NULL
      )
    ''');

    // Tabel Transaction Items
    await db.execute('''
      CREATE TABLE transaction_items (
        id TEXT PRIMARY KEY,
        transaction_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL CHECK(quantity > 0),
        price REAL NOT NULL,
        discount REAL DEFAULT 0,
        FOREIGN KEY (transaction_id) REFERENCES transactions(transaction_id) ON DELETE CASCADE
      )
    ''');

    // Tabel Settings
    await db.execute('''
      CREATE TABLE settings (
        id TEXT PRIMARY KEY DEFAULT 'default',
        store_name TEXT,
        store_address TEXT,
        store_logo TEXT,
        theme_mode TEXT DEFAULT 'light' CHECK(theme_mode IN ('light', 'dark')),
        printer_type TEXT DEFAULT '58mm' CHECK(printer_type IN ('58mm', '80mm')),
        google_account_id TEXT,
        last_sync TEXT,
        business_mode TEXT DEFAULT 'general'
      )
    ''');

    // Tabel Financial Transactions
    await db.execute('''
      CREATE TABLE financial_transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        category TEXT NOT NULL,
        amount REAL NOT NULL CHECK(amount >= 0),
        description TEXT NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Buat indexes untuk performa
    await db.execute(
        'CREATE INDEX idx_products_name ON products(name)');
    await db.execute(
        'CREATE UNIQUE INDEX idx_products_code ON products(code)');
    await db.execute(
        'CREATE INDEX idx_products_category ON products(category_id)');
    await db.execute(
        'CREATE INDEX idx_transactions_timestamp ON transactions(timestamp)');
    await db.execute(
        'CREATE INDEX idx_transactions_customer ON transactions(customer_id)');
    await db.execute(
        'CREATE INDEX idx_transaction_items_transaction ON transaction_items(transaction_id)');
    await db.execute(
        'CREATE INDEX idx_customers_name ON customers(name)');
    await db.execute(
        'CREATE INDEX idx_financial_transactions_date ON financial_transactions(date)');
    await db.execute(
        'CREATE INDEX idx_financial_transactions_type ON financial_transactions(type)');
    await db.execute(
        'CREATE INDEX idx_financial_transactions_category ON financial_transactions(category)');

    // Insert default settings
    await db.insert('settings', {
      'id': 'default',
      'store_name': 'Toko Saya',
      'store_address': '',
      'theme_mode': 'light',
      'printer_type': '58mm',
      'business_mode': 'general',
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database upgrades di sini
    if (oldVersion < 2) {
      // Version 2: Add image_path column to products table
      await db.execute('ALTER TABLE products ADD COLUMN image_path TEXT');
    }
    
    if (oldVersion < 3) {
      // Version 3: Add financial_transactions table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS financial_transactions (
          id TEXT PRIMARY KEY,
          type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
          category TEXT NOT NULL,
          amount REAL NOT NULL CHECK(amount >= 0),
          description TEXT NOT NULL,
          date TEXT NOT NULL,
          notes TEXT,
          createdAt TEXT NOT NULL,
          updatedAt TEXT NOT NULL
        )
      ''');

      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_financial_transactions_date ON financial_transactions(date)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_financial_transactions_type ON financial_transactions(type)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_financial_transactions_category ON financial_transactions(category)');
    }

    if (oldVersion < 4) {
      // Version 4: Add code column and unique index on products
      final prodCols = await db.rawQuery('PRAGMA table_info(products)');
      final prodColNames = prodCols.map((c) => c['name'] as String).toSet();
      if (!prodColNames.contains('code')) {
        await db.execute('ALTER TABLE products ADD COLUMN code TEXT');
      }
      await db.execute(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_products_code ON products(code)');
    }

    if (oldVersion < 5) {
      // Version 5: Tambah potongan harga khusus member pada tabel customers secara idempoten
      final custCols = await db.rawQuery('PRAGMA table_info(customers)');
      final custColNames = custCols.map((c) => c['name'] as String).toSet();
      if (!custColNames.contains('discount_type')) {
        await db.execute(
          "ALTER TABLE customers ADD COLUMN discount_type TEXT DEFAULT 'percent'",
        );
      }
      if (!custColNames.contains('discount_value')) {
        await db.execute(
          'ALTER TABLE customers ADD COLUMN discount_value REAL DEFAULT 0',
        );
      }
    }
  }

  /// Jalankan migrasi secara eksplisit untuk keperluan unit test upgrade DB
  Future<void> upgradeSchemaForTest(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    await _onUpgrade(db, oldVersion, newVersion);
  }

  // Method untuk clear database (untuk testing atau reset)
  Future<void> clearDatabase() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transaction_items');
      await txn.delete('transactions');
      await txn.delete('financial_transactions');
      await txn.delete('customers');
      await txn.delete('products');
      await txn.delete('categories');
    });
    // Tidak menghapus settings
  }

  // Method untuk close database
  Future<void> close() async {
    final db = _database;
    _database = null;
    _initFuture = null;
    if (db != null) {
      await db.close();
    }
  }
}
