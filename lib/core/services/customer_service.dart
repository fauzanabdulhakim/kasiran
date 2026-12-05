import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/customer.dart';

/// Service untuk mengelola pelanggan
class CustomerService {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final Uuid _uuid = const Uuid();

  void _validateDiscount(String discountType, double discountValue) {
    if (discountValue < 0) {
      throw ArgumentError('Potongan harga member tidak boleh negatif.');
    }
    if (Customer.normalizeDiscountType(discountType) ==
            Customer.discountTypePercent &&
        discountValue > 100) {
      throw ArgumentError('Potongan persen member maksimal 100%.');
    }
  }

  // Create Customer
  Future<Customer> createCustomer({
    required String name,
    String? phone,
    String? email,
    String discountType = Customer.discountTypePercent,
    double discountValue = 0,
  }) async {
    final normalizedType = Customer.normalizeDiscountType(discountType);
    _validateDiscount(normalizedType, discountValue);

    final db = await _dbHelper.database;
    final now = DateTime.now();

    final customer = Customer(
      id: _uuid.v4(),
      name: name,
      phone: phone,
      email: email,
      discountType: normalizedType,
      discountValue: discountValue,
      createdAt: now,
      updatedAt: now,
    );

    await db.insert('customers', customer.toMap());
    return customer;
  }

  // Get All Customers
  Future<List<Customer>> getAllCustomers({
    String? searchQuery,
    int? limit,
    int? offset,
  }) async {
    final db = await _dbHelper.database;

    String? whereClause;
    List<dynamic>? whereArgs;

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClause = 'name LIKE ? OR phone LIKE ? OR email LIKE ?';
      whereArgs = ['%$searchQuery%', '%$searchQuery%', '%$searchQuery%'];
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'customers',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'name ASC',
      limit: limit,
      offset: offset,
    );

    return maps.map((map) => Customer.fromMap(map)).toList();
  }

  // Get Customer by ID
  Future<Customer?> getCustomerById(String id) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Customer.fromMap(maps.first);
  }

  // Update Customer
  Future<int> updateCustomer(Customer customer) async {
    final normalizedType = Customer.normalizeDiscountType(customer.discountType);
    _validateDiscount(normalizedType, customer.discountValue);

    final db = await _dbHelper.database;

    final updatedCustomer = customer.copyWith(
      discountType: normalizedType,
      updatedAt: DateTime.now(),
    );

    return await db.update(
      'customers',
      updatedCustomer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  // Delete Customer
  Future<int> deleteCustomer(String id) async {
    final db = await _dbHelper.database;

    return await db.delete(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Update Customer Statistics (dipanggil setelah transaksi)
  Future<void> updateCustomerStats(
    String customerId,
    double transactionTotal,
  ) async {
    final db = await _dbHelper.database;

    await db.rawUpdate('''
      UPDATE customers 
      SET 
        total_transactions = total_transactions + 1,
        total_spent = total_spent + ?,
        updated_at = ?
      WHERE id = ?
    ''', [transactionTotal, DateTime.now().toIso8601String(), customerId]);
  }

  // Get Top Customers (berdasarkan total spent)
  Future<List<Customer>> getTopCustomers({int limit = 10}) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'customers',
      orderBy: 'total_spent DESC',
      limit: limit,
    );

    return maps.map((map) => Customer.fromMap(map)).toList();
  }

  // Search Customers
  Future<List<Customer>> searchCustomers(String query) async {
    return await getAllCustomers(searchQuery: query);
  }
}
