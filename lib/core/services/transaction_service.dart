import 'dart:math';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/transaction.dart';

/// Service untuk mengelola transaksi penjualan dengan integritas kalkulasi dan stok
class TransactionService {
  final DatabaseHelper _dbHelper;
  final Uuid _uuid;
  final Random _random = Random();

  TransactionService({
    DatabaseHelper? dbHelper,
    Uuid? uuid,
  })  : _dbHelper = dbHelper ?? DatabaseHelper(),
        _uuid = uuid ?? const Uuid();

  /// Generator ID Transaksi unik anti-kolisi dalam milidetik yang sama
  /// Format: TXN20261129114502123-482
  String _generateTransactionId() {
    final now = DateTime.now();
    final dateStr = DateFormat('yyyyMMdd').format(now);
    final timeStr = DateFormat('HHmmss').format(now);
    final millisStr = now.millisecond.toString().padLeft(3, '0');
    final randStr = _random.nextInt(1000).toString().padLeft(3, '0');
    return 'TXN$dateStr$timeStr$millisStr-$randStr';
  }

  /// Normalisasi batas akhir tanggal menjadi eksklusif hari berikutnya (half-open interval)
  /// Menghindari celah 999ms pada 23:59:59.001 - 23:59:59.999
  DateTime _exclusiveEndOfDay(DateTime endDate) {
    return DateTime(endDate.year, endDate.month, endDate.day + 1);
  }

  DateTime _startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Buat transaksi baru dengan validasi keras potongan harga, total, dan stok atomik
  Future<Transaction> createTransaction({
    required List<TransactionItem> items,
    required double paymentAmount,
    String? customerId,
    String? customerName,
    double additionalDiscount = 0,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Keranjang transaksi tidak boleh kosong.');
    }

    if (additionalDiscount < 0 || additionalDiscount.isNaN || additionalDiscount.isInfinite) {
      throw ArgumentError('Potongan harga tidak valid.');
    }

    if (paymentAmount < 0 || paymentAmount.isNaN || paymentAmount.isInfinite) {
      throw ArgumentError('Jumlah pembayaran tidak valid.');
    }

    double subtotal = 0;
    double subtotalAfterItemDiscount = 0;

    for (final item in items) {
      if (item.quantity <= 0) {
        throw ArgumentError('Jumlah item "${item.productName}" harus lebih dari 0.');
      }
      if (item.price < 0) {
        throw ArgumentError('Harga item "${item.productName}" tidak boleh negatif.');
      }
      if (item.discount < 0 || item.discount > 100) {
        throw ArgumentError('Diskon item "${item.productName}" harus antara 0% - 100%.');
      }

      subtotal += (item.price * item.quantity).roundToDouble();
      subtotalAfterItemDiscount += item.lineTotal;
    }

    final roundedAdditionalDiscount = additionalDiscount.roundToDouble();
    if (roundedAdditionalDiscount > subtotalAfterItemDiscount) {
      throw ArgumentError(
        'Potongan harga tidak boleh melebihi subtotal setelah diskon item.',
      );
    }

    final total = (subtotalAfterItemDiscount - roundedAdditionalDiscount).roundToDouble();
    if (total < 0) {
      throw ArgumentError('Total transaksi tidak boleh bernilai negatif.');
    }

    final roundedPayment = paymentAmount.roundToDouble();
    final changeAmount = (roundedPayment - total).roundToDouble();

    if (changeAmount < 0) {
      throw Exception('Jumlah pembayaran kurang dari total belanja.');
    }

    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    final transaction = Transaction(
      id: _uuid.v4(),
      transactionId: _generateTransactionId(),
      subtotal: subtotal,
      discount: roundedAdditionalDiscount,
      total: total,
      paymentAmount: roundedPayment,
      changeAmount: changeAmount,
      customerId: customerId,
      customerName: customerName,
      timestamp: now,
      items: items,
    );

    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      // Validasi kecukupan stok terlebih dahulu untuk setiap produk secara atomik
      final Map<String, int> requiredByProduct = {};
      final Map<String, String> nameByProduct = {};
      for (final item in items) {
        requiredByProduct[item.productId] =
            (requiredByProduct[item.productId] ?? 0) + item.quantity;
        nameByProduct[item.productId] = item.productName;
      }

      for (final entry in requiredByProduct.entries) {
        final rows = await txn.query(
          'products',
          columns: ['stock', 'name'],
          where: 'id = ?',
          whereArgs: [entry.key],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw Exception('Produk "${nameByProduct[entry.key]}" tidak ditemukan.');
        }
        final currentStock = (rows.first['stock'] as num).toInt();
        if (currentStock < entry.value) {
          throw Exception(
            'Stok "${rows.first['name']}" tidak mencukupi (tersedia: $currentStock, dibutuhkan: ${entry.value}).',
          );
        }
      }

      await txn.insert('transactions', transaction.toMap());

      for (final item in items) {
        final itemWithTransactionId = item.copyWith(
          transactionId: transaction.transactionId,
        );
        await txn.insert('transaction_items', itemWithTransactionId.toMap());

        // Kurangi stok dan perbarui timestamp updated_at
        await txn.rawUpdate(
          '''
          UPDATE products 
          SET stock = stock - ?, updated_at = ?
          WHERE id = ?
          ''',
          [item.quantity, nowIso, item.productId],
        );
      }

      // Perbarui statistik member jika transaksi terkait pelanggan
      if (customerId != null) {
        await txn.rawUpdate(
          '''
          UPDATE customers 
          SET 
            total_transactions = total_transactions + 1,
            total_spent = total_spent + ?,
            updated_at = ?
          WHERE id = ?
          ''',
          [total, nowIso, customerId],
        );
      }
    });

    return transaction;
  }

  /// Ambil seluruh transaksi dengan dukungan filter rentang tanggal half-open
  Future<List<Transaction>> getAllTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? customerId,
    String? customerNameQuery,
    int? limit,
    int? offset,
  }) async {
    final db = await _dbHelper.database;

    final conditions = <String>[];
    final whereArgs = <dynamic>[];

    if (startDate != null) {
      conditions.add('timestamp >= ?');
      whereArgs.add(_startOfDay(startDate).toIso8601String());
    }

    if (endDate != null) {
      conditions.add('timestamp < ?');
      whereArgs.add(_exclusiveEndOfDay(endDate).toIso8601String());
    }

    if (customerId != null) {
      conditions.add('customer_id = ?');
      whereArgs.add(customerId);
    }

    if (customerNameQuery != null && customerNameQuery.trim().isNotEmpty) {
      conditions.add('LOWER(COALESCE(customer_name, \'\')) LIKE ?');
      whereArgs.add('%${customerNameQuery.trim().toLowerCase()}%');
    }

    final whereClause = conditions.isNotEmpty ? conditions.join(' AND ') : null;

    final List<Map<String, dynamic>> maps = await db.query(
      'transactions',
      where: whereClause,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'timestamp DESC',
      limit: limit,
      offset: offset,
    );

    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  /// Ambil transaksi berdasarkan primary key ID beserta daftar item
  Future<Transaction?> getTransactionById(String id) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> transactionMaps = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (transactionMaps.isEmpty) return null;

    final items = await getTransactionItems(
      transactionMaps.first['transaction_id'] as String,
    );

    return Transaction.fromMap(transactionMaps.first, items: items);
  }

  /// Ambil transaksi berdasarkan nomor struk (transactionId) beserta daftar item
  Future<Transaction?> getTransactionByTransactionId(String transactionId) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> transactionMaps = await db.query(
      'transactions',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      limit: 1,
    );

    if (transactionMaps.isEmpty) return null;

    final items = await getTransactionItems(transactionId);
    return Transaction.fromMap(transactionMaps.first, items: items);
  }

  /// Ambil daftar item transaksi
  Future<List<TransactionItem>> getTransactionItems(String transactionId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'transaction_items',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
    );

    return maps.map((map) => TransactionItem.fromMap(map)).toList();
  }

  /// Total penjualan harian (menggunakan half-open interval bebas celah 999ms)
  Future<double> getDailySales(DateTime date) async {
    final db = await _dbHelper.database;

    final startOfDay = _startOfDay(date);
    final nextDay = _exclusiveEndOfDay(date);

    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total), 0) as total_sales
      FROM transactions
      WHERE timestamp >= ? AND timestamp < ?
      ''',
      [startOfDay.toIso8601String(), nextDay.toIso8601String()],
    );

    return (result.first['total_sales'] as num?)?.toDouble() ?? 0;
  }

  /// Ringkasan penjualan per periode (juga mendukung sinkronisasi pencarian nama pelanggan)
  Future<Map<String, dynamic>> getSalesSummary({
    required DateTime startDate,
    required DateTime endDate,
    String? customerNameQuery,
  }) async {
    final db = await _dbHelper.database;

    final conditions = <String>[
      'timestamp >= ?',
      'timestamp < ?',
    ];
    final args = <dynamic>[
      _startOfDay(startDate).toIso8601String(),
      _exclusiveEndOfDay(endDate).toIso8601String(),
    ];

    if (customerNameQuery != null && customerNameQuery.trim().isNotEmpty) {
      conditions.add('LOWER(COALESCE(customer_name, \'\')) LIKE ?');
      args.add('%${customerNameQuery.trim().toLowerCase()}%');
    }

    final result = await db.rawQuery(
      '''
      SELECT 
        COUNT(*) as transaction_count,
        COALESCE(SUM(total), 0) as total_sales,
        COALESCE(SUM(discount), 0) as total_discount,
        COALESCE(AVG(total), 0) as average_transaction
      FROM transactions
      WHERE ${conditions.join(' AND ')}
      ''',
      args,
    );

    final data = result.first;
    return {
      'transactionCount': (data['transaction_count'] as num?)?.toInt() ?? 0,
      'totalSales': (data['total_sales'] as num?)?.toDouble() ?? 0,
      'totalDiscount': (data['total_discount'] as num?)?.toDouble() ?? 0,
      'averageTransaction': (data['average_transaction'] as num?)?.toDouble() ?? 0,
    };
  }

  /// Produk terlaris dengan pendapatan bersih setelah diskon item
  Future<List<Map<String, dynamic>>> getBestSellingProducts({
    DateTime? startDate,
    DateTime? endDate,
    int limit = 10,
  }) async {
    final db = await _dbHelper.database;

    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (startDate != null && endDate != null) {
      whereClause = 'WHERE t.timestamp >= ? AND t.timestamp < ?';
      whereArgs = [
        _startOfDay(startDate).toIso8601String(),
        _exclusiveEndOfDay(endDate).toIso8601String(),
      ];
    }

    final result = await db.rawQuery(
      '''
      SELECT 
        ti.product_id,
        ti.product_name,
        SUM(ti.quantity) as total_quantity,
        SUM(ROUND(ti.price * (1.0 - COALESCE(ti.discount, 0) / 100.0)) * ti.quantity) as total_revenue
      FROM transaction_items ti
      JOIN transactions t ON ti.transaction_id = t.transaction_id
      $whereClause
      GROUP BY ti.product_id, ti.product_name
      ORDER BY total_quantity DESC
      LIMIT ?
      ''',
      [...whereArgs, limit],
    );

    return result
        .map(
          (row) => {
            'productId': row['product_id'],
            'productName': row['product_name'],
            'totalQuantity': (row['total_quantity'] as num?)?.toInt() ?? 0,
            'totalRevenue': (row['total_revenue'] as num?)?.toDouble() ?? 0.0,
          },
        )
        .toList();
  }

  /// Statistik pelanggan per periode (half-open interval)
  Future<Map<String, Map<String, dynamic>>> getCustomerStatsByPeriod({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await _dbHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT 
        customer_id, 
        COUNT(*) as tx_count, 
        COALESCE(SUM(total), 0) as total_spent
      FROM transactions
      WHERE timestamp >= ? AND timestamp < ? AND customer_id IS NOT NULL
      GROUP BY customer_id
      ''',
      [
        _startOfDay(startDate).toIso8601String(),
        _exclusiveEndOfDay(endDate).toIso8601String(),
      ],
    );

    final Map<String, Map<String, dynamic>> stats = {};
    for (final row in result) {
      final customerId = row['customer_id'] as String?;
      if (customerId == null) continue;
      stats[customerId] = {
        'tx_count': (row['tx_count'] as num?)?.toInt() ?? 0,
        'total_spent': (row['total_spent'] as num?)?.toDouble() ?? 0.0,
      };
    }

    return stats;
  }
}
