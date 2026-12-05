import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kasiran/core/database/database_helper.dart';
import 'package:kasiran/core/models/business_mode.dart';
import 'package:kasiran/core/models/financial_transaction.dart';
import 'package:kasiran/core/models/product.dart';
import 'package:kasiran/core/models/transaction.dart';
import 'package:kasiran/core/providers/customer_provider.dart';
import 'package:kasiran/core/providers/dashboard_provider.dart';
import 'package:kasiran/core/providers/financial_provider.dart';
import 'package:kasiran/core/providers/inventory_provider.dart';
import 'package:kasiran/core/providers/report_provider.dart';
import 'package:kasiran/core/providers/settings_provider.dart';
import 'package:kasiran/core/services/transaction_service.dart';
import 'package:kasiran/core/utils/text_formatter.dart';
import 'package:kasiran/features/cashier/models/cart_item.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;

  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await DatabaseHelper.instance.createSchemaForTest(db);
    await DatabaseHelper.useTestDatabase(db);
  });

  tearDown(() async {
    await db.close();
    DatabaseHelper.resetTestDatabase();
  });

  group('InventoryProvider - CRUD Produk & Kategori + Validasi Duplikasi', () {
    test('CRUD kategori & penolakan kategori kosong atau duplikat', () async {
      final provider = InventoryProvider();
      await provider.loadAll();
      expect(provider.hasLoaded, isTrue);
      expect(provider.categories, isEmpty);

      // Tambah kategori valid
      final cat = await provider.createCategory('minuman dingin');
      expect(cat.name, 'Minuman Dingin');
      expect(provider.categories.length, 1);

      // Tolak kategori kosong
      expect(() => provider.createCategory('   '), throwsArgumentError);

      // Tolak kategori duplikat dengan pesan ramah
      await expectLater(
        () => provider.createCategory('MINUMAN DINGIN'),
        throwsA(
          predicate((e) => e.toString().contains('sudah ada')),
        ),
      );

      // Rename kategori menyinkronkan products.category_name
      final prod = await provider.createProduct(
        name: 'Es Jeruk',
        code: 'BRG-001',
        categoryId: cat.id,
        categoryName: cat.name,
        price: 7000,
        stock: 30,
      );
      await provider.updateCategory(cat.copyWith(name: 'Minuman Segar'));
      expect(provider.categories.first.name, 'Minuman Segar');
      expect(provider.products.first.categoryName, 'Minuman Segar');

      // Tolak kode barcode duplikat
      await expectLater(
        () => provider.createProduct(
          name: 'Produk Duplikat',
          code: 'BRG-001',
          price: 5000,
          stock: 5,
        ),
        throwsA(
          predicate((e) => e.toString().contains('sudah digunakan produk lain')),
        ),
      );

      // Cari berdasarkan kode
      final found = await provider.findByCode('BRG-001');
      expect(found?.id, prod.id);

      // Hapus kategori -> produk tetap ada tanpa kategori
      await provider.deleteCategory(cat.id);
      expect(provider.categories, isEmpty);
      expect(provider.products.first.categoryId, isNull);

      // Hapus produk
      await provider.deleteProduct(prod.id);
      expect(provider.products, isEmpty);
    });
  });

  group('CustomerProvider, DashboardProvider & ReportProvider', () {
    test('Sinkronisasi transaksi terhadap Dashboard, Laporan & Member', () async {
      final inventory = InventoryProvider();
      final customers = CustomerProvider();
      final dashboard = DashboardProvider();
      final report = ReportProvider();
      final txService = TransactionService();

      final prod = await inventory.createProduct(
        name: 'Nasi Uduk',
        price: 15000,
        stock: 5, // stok menipis <= 10
      );
      await customers.createCustomer(
        name: 'Andi Wijaya',
        phone: '081234567890',
      );
      final member = customers.customers.first;

      await txService.createTransaction(
        items: [
          TransactionItem(
            id: 'item-1',
            transactionId: '',
            productId: prod.id,
            productName: prod.name,
            quantity: 2,
            price: prod.price,
            discount: 0,
          ),
        ],
        paymentAmount: 50000,
        additionalDiscount: 5000,
        customerId: member.id,
        customerName: member.name,
      );

      // DashboardProvider
      await dashboard.loadDashboardData();
      expect(dashboard.todayTransactions, 1);
      expect(dashboard.todaySales, 25000);
      expect(dashboard.lowStockProducts.length, 1);
      expect(dashboard.recentTransactions.length, 1);

      // ReportProvider
      report.setPeriod('today');
      await report.loadReport();
      expect(report.transactions.length, 1);
      expect(report.summary['totalSales'], 25000);
      expect(report.summary['totalDiscount'], 5000);

      // Filter custom period & debounce query
      report.setPeriod('week');
      await report.loadReport();
      expect(report.transactions.length, 1);

      report.setCustomerQueryDebounced('Andi');
      await Future.delayed(const Duration(milliseconds: 350));
      expect(report.transactions.length, 1);

      report.dispose();

      // CustomerProvider update & delete
      await customers.loadCustomers();
      expect(customers.customers.first.totalTransactions, 1);
      expect(customers.customers.first.totalSpent, 25000);

      await customers.updateCustomer(
        customers.customers.first.copyWith(name: 'Andi Pratama'),
      );
      expect(customers.customers.first.name, 'Andi Pratama');

      await customers.deleteCustomer(member.id);
      expect(customers.customers, isEmpty);
    });
  });

  group('FinancialProvider & SettingsProvider', () {
    test('FinancialProvider CRUD, ringkasan, kategori & filter tanggal', () async {
      final financial = FinancialProvider();
      final now = DateTime.now();

      final income = FinancialTransaction(
        id: 'fin-1',
        type: 'income',
        category: 'sales',
        amount: 500000,
        description: 'Omzet Hari Ini',
        date: now,
        createdAt: now,
        updatedAt: now,
      );
      final expense = FinancialTransaction(
        id: 'fin-2',
        type: 'expense',
        category: 'operational',
        amount: 120000,
        description: 'Beli Bahan',
        date: now,
        createdAt: now,
        updatedAt: now,
      );

      await financial.addTransaction(income);
      await financial.addTransaction(expense);
      expect(financial.transactions.length, 2);
      expect(financial.summary?.totalIncome, 500000);
      expect(financial.summary?.totalExpense, 120000);
      expect(financial.summary?.profit, 380000);

      final catSummary = await financial.getSummaryByCategory(type: 'expense');
      expect(catSummary['operational'], 120000);

      await financial.updateTransaction(expense.copyWith(amount: 100000));
      expect(financial.summary?.profit, 400000);

      await financial.deleteTransaction('fin-2');
      expect(financial.transactions.length, 1);
    });

    test('SettingsProvider inisialisasi, update toko, tema, printer & mode bisnis', () async {
      final settings = SettingsProvider();
      await settings.initialize();
      expect(settings.themeMode, 'light');

      await settings.updateStoreInfo(
        storeName: 'Toko Kasiran',
        storeAddress: 'Jl. Merdeka 1',
      );
      expect(settings.storeName, 'Toko Kasiran');
      expect(settings.storeAddress, 'Jl. Merdeka 1');

      await settings.toggleTheme();
      expect(settings.themeMode, 'dark');

      await settings.updatePrinterType('80mm');
      expect(settings.printerType, '80mm');

      await settings.updateBusinessMode('restaurant');
      expect(settings.businessMode, 'restaurant');
    });
  });

  group('Utilities & Models', () {
    test('TextFormatter, BusinessMode & CartItem', () {
      expect(TextFormatter.capitalizeWords('nasi goreng spesial'), 'Nasi Goreng Spesial');
      expect(TextFormatter.capitalizeWords(''), '');
      expect(TextFormatter.capitalizeSentence('halo dunia'), 'Halo dunia');

      expect(BusinessMode.getById('general')?.id, 'general');
      expect(BusinessMode.getById('tidak-ada'), isNull);

      final inventory = InventoryProvider();
      expect(inventory.isLoading, isFalse);

      final now = DateTime.now();
      final item = CartItem(
        product: Product(
          id: 'p1',
          name: 'Teh',
          price: 10000,
          stock: 10,
          discount: 10,
          createdAt: now,
          updatedAt: now,
        ),
        quantity: 3,
      );
      expect(item.totalPrice, 27000);
    });
  });
}
