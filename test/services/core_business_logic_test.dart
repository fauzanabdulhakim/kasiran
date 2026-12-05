import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kasiran/core/database/database_helper.dart';
import 'package:kasiran/core/models/financial_transaction.dart';
import 'package:kasiran/core/models/product.dart';
import 'package:kasiran/core/models/transaction.dart';
import 'package:kasiran/core/services/category_service.dart';
import 'package:kasiran/core/services/financial_service.dart';
import 'package:kasiran/core/services/product_service.dart';
import 'package:kasiran/core/services/transaction_service.dart';
import 'package:kasiran/features/financial/services/financial_export_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late ProductService productService;
  late CategoryService categoryService;
  late TransactionService transactionService;
  late FinancialService financialService;

  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await DatabaseHelper.instance.createSchemaForTest(db);
    await DatabaseHelper.useTestDatabase(db);

    productService = ProductService();
    categoryService = CategoryService();
    transactionService = TransactionService();
    financialService = FinancialService();
  });

  tearDown(() async {
    await db.close();
    DatabaseHelper.resetTestDatabase();
  });

  group('Integritas Database, Transaksi & Kalkulasi POS (SQLite Nyata)', () {
    test('PRAGMA foreign_keys aktif dan ON DELETE SET NULL bekerja', () async {
      final fkResult = await db.rawQuery('PRAGMA foreign_keys');
      expect(fkResult.first['foreign_keys'], 1);

      final cat = await categoryService.createCategory('Minuman');
      final prod = await productService.createProduct(
        name: 'Es Teh',
        categoryId: cat.id,
        categoryName: cat.name,
        price: 5000,
        stock: 20,
      );

      // Update nama kategori harus otomatis menyinkronkan products.category_name
      await categoryService.updateCategory(cat.copyWith(name: 'Minuman Dingin'));
      final afterRename = await productService.getProductById(prod.id);
      expect(afterRename?.categoryName, 'Minuman Dingin');

      // Hapus kategori -> category_id di produk menjadi null
      await categoryService.deleteCategory(cat.id);
      final afterDelete = await productService.getProductById(prod.id);
      expect(afterDelete?.categoryId, isNull);
    });

    test('P0: Menolak potongan harga melebihi subtotal (mencegah total negatif)', () async {
      final prod = await productService.createProduct(
        name: 'Kopi Hitam',
        price: 10000,
        stock: 10,
      );

      expect(
        () => transactionService.createTransaction(
          items: [
            TransactionItem(
              id: 'item-1',
              transactionId: '',
              productId: prod.id,
              productName: prod.name,
              quantity: 1,
              price: prod.price,
              discount: 0,
            ),
          ],
          paymentAmount: 0,
          additionalDiscount: 50000, // Lebih besar dari subtotal 10.000
        ),
        throwsArgumentError,
      );

      // Stok tidak boleh berkurang saat transaksi ditolak
      final reloaded = await productService.getProductById(prod.id);
      expect(reloaded?.stock, 10);
    });

    test('P0: Menolak keranjang kosong dan stok tidak mencukupi secara atomik', () async {
      final prod = await productService.createProduct(
        name: 'Roti Bakar',
        price: 15000,
        stock: 2,
      );

      expect(
        () => transactionService.createTransaction(
          items: const [],
          paymentAmount: 15000,
        ),
        throwsArgumentError,
      );

      await expectLater(
        transactionService.createTransaction(
          items: [
            TransactionItem(
              id: 'item-1',
              transactionId: '',
              productId: prod.id,
              productName: prod.name,
              quantity: 5, // Melebihi stok 2
              price: prod.price,
            ),
          ],
          paymentAmount: 100000,
        ),
        throwsException,
      );

      final reloaded = await productService.getProductById(prod.id);
      expect(reloaded?.stock, 2);
    });

    test('Anti-kolisi transactionId saat transaksi cepat beruntun & diskon item di produk terlaris', () async {
      final prod = await productService.createProduct(
        name: 'Nasi Goreng',
        price: 20000,
        stock: 50,
        discount: 10, // Harga akhir Rp 18.000
      );

      final txIds = <String>{};
      for (int i = 0; i < 5; i++) {
        final tx = await transactionService.createTransaction(
          items: [
            TransactionItem(
              id: 'item-$i',
              transactionId: '',
              productId: prod.id,
              productName: prod.name,
              quantity: 1,
              price: prod.price,
              discount: prod.discount,
            ),
          ],
          paymentAmount: 20000,
        );
        txIds.add(tx.transactionId);
        expect(tx.total, 18000);
        expect(tx.changeAmount, 2000);
      }

      // Semua 5 ID transaksi harus unik meski dibuat dalam detik yang sama
      expect(txIds.length, 5);

      // Produk terlaris harus menghitung pendapatan bersih setelah diskon (5 x 18.000 = 90.000)
      final bestSelling = await transactionService.getBestSellingProducts();
      expect(bestSelling.length, 1);
      expect(bestSelling.first['totalQuantity'], 5);
      expect(bestSelling.first['totalRevenue'], 90000.0);
    });

    test('Product.copyWith mendukung clearCode dan clearImagePath', () {
      final now = DateTime.now();
      final p = Product(
        id: 'p1',
        name: 'Teh Botol',
        code: '899123456',
        imagePath: '/tmp/foto.jpg',
        price: 6000,
        stock: 15,
        createdAt: now,
        updatedAt: now,
      );

      final cleared = p.copyWith(clearCode: true, clearImagePath: true);
      expect(cleared.code, isNull);
      expect(cleared.imagePath, isNull);
      expect(cleared.name, 'Teh Botol');
    });

    test('FinancialService SQL SUM/GROUP BY & half-open interval bebas celah 999ms', () async {
      final targetDay = DateTime(2026, 11, 29);
      final lateTx = FinancialTransaction(
        id: 'fin-1',
        type: 'income',
        category: 'sales',
        amount: 250000,
        description: 'Penjualan malam',
        date: DateTime(2026, 11, 29, 23, 59, 59, 950), // 950ms sebelum tengah malam
        createdAt: targetDay,
        updatedAt: targetDay,
      );
      final nextDayTx = FinancialTransaction(
        id: 'fin-2',
        type: 'expense',
        category: 'supplies',
        amount: 50000,
        description: 'Belanja bahan besok',
        date: DateTime(2026, 11, 30, 0, 0, 1),
        createdAt: targetDay,
        updatedAt: targetDay,
      );

      await financialService.addTransaction(lateTx);
      await financialService.addTransaction(nextDayTx);

      // Transaksi 23:59:59.950 wajib masuk tanggal 29 Nov, dan transaksi 30 Nov tidak boleh masuk
      final summary29 = await financialService.getSummary(
        startDate: targetDay,
        endDate: targetDay,
      );
      expect(summary29.totalIncome, 250000);
      expect(summary29.totalExpense, 0);
      expect(summary29.transactionCount, 1);

      // Monthly summary harus mengembalikan 12 bulan dengan total November akurat
      final monthly = await financialService.getMonthlySummary(2026);
      expect(monthly.length, 12);
      expect(monthly['2026-11']?.totalIncome, 250000);
      expect(monthly['2026-11']?.totalExpense, 50000);
    });

    test('FinancialExportService menetralisir CSV Formula Injection', () {
      expect(FinancialExportService.sanitizeCsvCell('=SUM(A1:A10)'), '"\'=SUM(A1:A10)"');
      expect(FinancialExportService.sanitizeCsvCell('+cmd|/C calc'), '"\'+cmd|/C calc"');
      expect(FinancialExportService.sanitizeCsvCell('-1+1'), '"\'-1+1"');
      expect(FinancialExportService.sanitizeCsvCell('@evil'), '"\'@evil"');
      expect(FinancialExportService.sanitizeCsvCell('Kopi "Robusta", Panas'), '"Kopi ""Robusta"", Panas"');
    });
  });
}
