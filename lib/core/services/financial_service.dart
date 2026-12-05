import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/financial_transaction.dart';

/// Financial Service
/// Service untuk mengelola transaksi keuangan dengan agregasi SQL murni & half-open date boundary
class FinancialService {
  final DatabaseHelper _dbHelper;

  FinancialService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  static const String tableName = 'financial_transactions';

  /// Pastikan tabel financial_transactions selalu ada (tahan DB hasil restore/upgrade parsial)
  Future<Database> _getReadyDatabase() async {
    final db = await _dbHelper.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableName (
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
    return db;
  }

  DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime _exclusiveNextDay(DateTime date) =>
      DateTime(date.year, date.month, date.day + 1);

  /// Ambil seluruh transaksi keuangan
  Future<List<FinancialTransaction>> getAllTransactions() async {
    final db = await _getReadyDatabase();
    final List<Map<String, dynamic>> maps = await db.query(
      tableName,
      orderBy: 'date DESC',
    );
    return List.generate(
      maps.length,
      (i) => FinancialTransaction.fromMap(maps[i]),
    );
  }

  /// Ambil transaksi berdasarkan tipe ('income' / 'expense')
  Future<List<FinancialTransaction>> getTransactionsByType(String type) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableName,
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'date DESC',
    );
    return List.generate(
      maps.length,
      (i) => FinancialTransaction.fromMap(maps[i]),
    );
  }

  /// Ambil transaksi berdasarkan rentang tanggal (half-open interval [startOfDay, nextDayStart))
  Future<List<FinancialTransaction>> getTransactionsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableName,
      where: 'date >= ? AND date < ?',
      whereArgs: [
        _startOfDay(startDate).toIso8601String(),
        _exclusiveNextDay(endDate).toIso8601String(),
      ],
      orderBy: 'date DESC',
    );
    return List.generate(
      maps.length,
      (i) => FinancialTransaction.fromMap(maps[i]),
    );
  }

  /// Ambil transaksi berdasarkan kategori
  Future<List<FinancialTransaction>> getTransactionsByCategory(
    String category,
  ) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableName,
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'date DESC',
    );
    return List.generate(
      maps.length,
      (i) => FinancialTransaction.fromMap(maps[i]),
    );
  }

  /// Ambil transaksi berdasarkan ID
  Future<FinancialTransaction?> getTransactionById(String id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return FinancialTransaction.fromMap(maps.first);
  }

  /// Tambah transaksi keuangan (validasi nominal > 0 agar grafik bebas NaN%)
  Future<void> addTransaction(FinancialTransaction transaction) async {
    if (transaction.amount <= 0) {
      throw ArgumentError('Nominal transaksi keuangan harus lebih dari 0.');
    }
    final db = await _dbHelper.database;
    await db.insert(
      tableName,
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Perbarui transaksi keuangan
  Future<void> updateTransaction(FinancialTransaction transaction) async {
    if (transaction.amount <= 0) {
      throw ArgumentError('Nominal transaksi keuangan harus lebih dari 0.');
    }
    final db = await _dbHelper.database;
    await db.update(
      tableName,
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  /// Hapus transaksi keuangan
  Future<void> deleteTransaction(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Ringkasan keuangan langsung menggunakan agregasi SQL (SUM & COUNT) — bebas muat seluruh baris ke RAM
  Future<FinancialSummary> getSummary({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await _getReadyDatabase();

    String whereClause = '';
    List<dynamic> whereArgs = [];
    if (startDate != null && endDate != null) {
      whereClause = 'WHERE date >= ? AND date < ?';
      whereArgs = [
        _startOfDay(startDate).toIso8601String(),
        _exclusiveNextDay(endDate).toIso8601String(),
      ];
    }

    final result = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense,
        COUNT(*) AS tx_count
      FROM $tableName
      $whereClause
      ''',
      whereArgs,
    );

    if (result.isEmpty) {
      return FinancialSummary(
        totalIncome: 0,
        totalExpense: 0,
        profit: 0,
        profitMargin: 0,
        transactionCount: 0,
      );
    }

    final row = result.first;
    final totalIncome = (row['total_income'] as num?)?.toDouble() ?? 0.0;
    final totalExpense = (row['total_expense'] as num?)?.toDouble() ?? 0.0;
    final txCount = (row['tx_count'] as num?)?.toInt() ?? 0;

    final profit = totalIncome - totalExpense;
    final profitMargin = totalIncome > 0 ? (profit / totalIncome) * 100 : 0.0;

    return FinancialSummary(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      profit: profit,
      profitMargin: profitMargin.isFinite ? profitMargin : 0.0,
      transactionCount: txCount,
    );
  }

  /// Ringkasan per kategori langsung via SQL GROUP BY
  Future<Map<String, double>> getSummaryByCategory({
    String? type,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await _getReadyDatabase();

    final conditions = <String>[];
    final whereArgs = <dynamic>[];

    if (startDate != null && endDate != null) {
      conditions.add('date >= ? AND date < ?');
      whereArgs.addAll([
        _startOfDay(startDate).toIso8601String(),
        _exclusiveNextDay(endDate).toIso8601String(),
      ]);
    }

    if (type != null) {
      conditions.add('type = ?');
      whereArgs.add(type);
    }

    final whereClause =
        conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';

    final result = await db.rawQuery(
      '''
      SELECT category, COALESCE(SUM(amount), 0) AS total_amount
      FROM $tableName
      $whereClause
      GROUP BY category
      ORDER BY total_amount DESC
      ''',
      whereArgs,
    );

    final Map<String, double> categoryTotals = {};
    for (final row in result) {
      final rawCategory = row['category'];
      final category =
          (rawCategory is String && rawCategory.isNotEmpty) ? rawCategory : 'other_expense';
      categoryTotals[category] =
          (categoryTotals[category] ?? 0.0) +
          ((row['total_amount'] as num?)?.toDouble() ?? 0.0);
    }

    return categoryTotals;
  }

  /// Ringkasan bulanan dalam SATU query SQL GROUP BY (menggantikan 12 query N+1)
  Future<Map<String, FinancialSummary>> getMonthlySummary(int year) async {
    final db = await _getReadyDatabase();
    final startOfYear = DateTime(year, 1, 1);
    final startOfNextYear = DateTime(year + 1, 1, 1);

    final rows = await db.rawQuery(
      '''
      SELECT
        substr(date, 1, 7) AS ym,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense,
        COUNT(*) AS tx_count
      FROM $tableName
      WHERE date >= ? AND date < ?
      GROUP BY ym
      ''',
      [startOfYear.toIso8601String(), startOfNextYear.toIso8601String()],
    );

    final byMonth = <String, FinancialSummary>{};
    for (final row in rows) {
      final ym = row['ym'] as String?;
      if (ym == null || ym.isEmpty) continue;
      final totalIncome = (row['total_income'] as num?)?.toDouble() ?? 0.0;
      final totalExpense = (row['total_expense'] as num?)?.toDouble() ?? 0.0;
      final txCount = (row['tx_count'] as num?)?.toInt() ?? 0;
      final profit = totalIncome - totalExpense;
      final margin = totalIncome > 0 ? (profit / totalIncome) * 100 : 0.0;

      byMonth[ym] = FinancialSummary(
        totalIncome: totalIncome,
        totalExpense: totalExpense,
        profit: profit,
        profitMargin: margin.isFinite ? margin : 0.0,
        transactionCount: txCount,
      );
    }

    final Map<String, FinancialSummary> monthlySummaries = {};
    for (int month = 1; month <= 12; month++) {
      final key = '$year-${month.toString().padLeft(2, '0')}';
      monthlySummaries[key] = byMonth[key] ??
          FinancialSummary(
            totalIncome: 0,
            totalExpense: 0,
            profit: 0,
            profitMargin: 0,
            transactionCount: 0,
          );
    }

    return monthlySummaries;
  }

  /// Hapus seluruh transaksi keuangan
  Future<void> deleteAllTransactions() async {
    final db = await _dbHelper.database;
    await db.delete(tableName);
  }
}
