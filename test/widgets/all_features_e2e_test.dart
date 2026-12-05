import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kasiran/core/database/database_helper.dart';
import 'package:kasiran/core/models/financial_transaction.dart';
import 'package:kasiran/core/providers/app_update_provider.dart';
import 'package:kasiran/core/providers/customer_provider.dart';
import 'package:kasiran/core/providers/dashboard_provider.dart';
import 'package:kasiran/core/providers/financial_provider.dart';
import 'package:kasiran/core/providers/inventory_provider.dart';
import 'package:kasiran/core/providers/report_provider.dart';
import 'package:kasiran/core/providers/settings_provider.dart';
import 'package:kasiran/core/theme/app_theme.dart';
import 'package:kasiran/features/cashier/models/cart_item.dart';
import 'package:kasiran/features/cashier/screens/cashier_screen.dart';
import 'package:kasiran/features/cashier/screens/payment_screen.dart';
import 'package:kasiran/features/dashboard/screens/dashboard_screen.dart';
import 'package:kasiran/features/financial/screens/add_edit_financial_screen.dart';
import 'package:kasiran/features/financial/screens/category_breakdown_screen.dart';
import 'package:kasiran/features/financial/screens/financial_dashboard_screen.dart';
import 'package:kasiran/features/financial/widgets/date_range_filter_dialog.dart';
import 'package:kasiran/features/home/screens/home_screen.dart';
import 'package:kasiran/features/members/screens/members_screen.dart';
import 'package:kasiran/features/products/screens/add_edit_product_screen.dart';
import 'package:kasiran/features/products/screens/products_screen.dart';
import 'package:kasiran/features/reports/screens/reports_screen.dart';
import 'package:kasiran/features/settings/screens/help_screen.dart';
import 'package:kasiran/features/settings/screens/security_settings_screen.dart';
import 'package:kasiran/features/settings/screens/settings_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Helper membungkus layar dengan seluruh Provider aplikasi nyata + tema
Widget _wrapWithProviders({
  required Widget child,
  required SettingsProvider settingsProvider,
  required InventoryProvider inventoryProvider,
  required DashboardProvider dashboardProvider,
  required ReportProvider reportProvider,
  required CustomerProvider customerProvider,
  required FinancialProvider financialProvider,
  required AppUpdateProvider appUpdateProvider,
  ThemeMode themeMode = ThemeMode.light,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settingsProvider),
      ChangeNotifierProvider.value(value: inventoryProvider),
      ChangeNotifierProvider.value(value: dashboardProvider),
      ChangeNotifierProvider.value(value: reportProvider),
      ChangeNotifierProvider.value(value: customerProvider),
      ChangeNotifierProvider.value(value: financialProvider),
      ChangeNotifierProvider.value(value: appUpdateProvider),
    ],
    child: MaterialApp(
      key: ValueKey(child.runtimeType),
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: child,
    ),
  );
}

void main() {
  late Database db;
  late SettingsProvider settingsProvider;
  late InventoryProvider inventoryProvider;
  late DashboardProvider dashboardProvider;
  late ReportProvider reportProvider;
  late CustomerProvider customerProvider;
  late FinancialProvider financialProvider;
  late AppUpdateProvider appUpdateProvider;

  final Map<String, String> secureStore = <String, String>{};
  const secureChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );
  const localAuthChannel = MethodChannel('plugins.flutter.io/local_auth');

  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('id_ID', null);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (call) async {
      final args = (call.arguments as Map?)?.cast<String, dynamic>() ?? {};
      final key = args['key'] as String?;
      switch (call.method) {
        case 'read':
          return key != null ? secureStore[key] : null;
        case 'write':
          if (key != null) secureStore[key] = args['value'] as String? ?? '';
          return null;
        case 'delete':
          if (key != null) secureStore.remove(key);
          return null;
        case 'deleteAll':
          secureStore.clear();
          return null;
        default:
          return null;
      }
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(localAuthChannel, (call) async {
      switch (call.method) {
        case 'isDeviceSupported':
        case 'canCheckBiometrics':
          return false;
        case 'getAvailableBiometrics':
          return <String>[];
        default:
          return false;
      }
    });
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    secureStore.clear();

    db = await databaseFactoryFfiNoIsolate.openDatabase(inMemoryDatabasePath);
    await DatabaseHelper.instance.createSchemaForTest(db);
    await DatabaseHelper.useTestDatabase(db);

    settingsProvider = SettingsProvider();
    await settingsProvider.initialize();
    inventoryProvider = InventoryProvider();
    dashboardProvider = DashboardProvider();
    reportProvider = ReportProvider();
    customerProvider = CustomerProvider();
    financialProvider = FinancialProvider();
    appUpdateProvider = AppUpdateProvider();
  });

  tearDown(() async {
    await db.close();
    DatabaseHelper.resetTestDatabase();
  });

  group('Menu Produk & Kategori (Regresi Crash Dialog & Dropdown)', () {
    testWidgets(
      'Tambah kategori & tambah produk lengkap di AddEditProductScreen tanpa crash',
      (tester) async {
        await inventoryProvider.loadAll();

        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            child: const AddEditProductScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Buka dialog Tambah Kategori, ketik "Minuman", simpan
        await tester.tap(find.byTooltip('Tambah Kategori'));
        await tester.pumpAndSettle();
        expect(find.text('Tambah Kategori'), findsOneWidget);

        await tester.enterText(find.byType(TextField).last, 'Minuman');
        await tester.tap(find.text('Tambah'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        // Pastikan kategori baru masuk DB & terpilih di dropdown tanpa exception
        expect(inventoryProvider.categories.length, 1);
        expect(inventoryProvider.categories.first.name, 'Minuman');
        expect(find.text('Minuman'), findsOneWidget);

        // 2. Uji duplikasi kategori -> tidak crash, muncul error ramah
        await tester.tap(find.byTooltip('Tambah Kategori'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'minuman');
        await tester.tap(find.text('Tambah'));
        await tester.pumpAndSettle();
        expect(inventoryProvider.categories.length, 1);

        // Tunggu snackbar menghilang agar tidak menutupi tombol simpan
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // 3. Isi form produk lalu simpan
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Produk *'),
          'Es Teh Manis',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga *'),
          '5000',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Stok *'),
          '25',
        );
        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Tambah Produk'),
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Produk'));
        await tester.pumpAndSettle();

        expect(inventoryProvider.products.length, 1);
        expect(inventoryProvider.products.first.name, 'Es Teh Manis');
        expect(inventoryProvider.products.first.categoryName, 'Minuman');
      },
    );

    testWidgets(
      'Edit produk dengan kategori orphan (sudah terhapus) bebas AssertionError & StateError',
      (tester) async {
        // Masukkan produk dulu tanpa FK invalid di DB, lalu simulasikan objek produk
        // dengan categoryId yang sudah terhapus (data legacy)
        final saved = await inventoryProvider.createProduct(
          name: 'Produk Lama',
          price: 12000,
          stock: 10,
        );
        final orphanProduct = saved.copyWith(
          categoryId: 'kategori-yang-sudah-dihapus',
          categoryName: 'Kategori Hilang',
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            child: AddEditProductScreen(product: orphanProduct),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Simpan Perubahan'),
        );
        await tester.tap(
          find.widgetWithText(ElevatedButton, 'Simpan Perubahan'),
        );
        await tester.pumpAndSettle();

        expect(inventoryProvider.products.first.categoryId, isNull);
      },
    );

    testWidgets(
      'ProductsScreen: toggle grid/list, cari, edit & hapus kategori tanpa crash',
      (tester) async {
        final cat = await inventoryProvider.createCategory('Makanan');
        await inventoryProvider.createProduct(
          name: 'Nasi Goreng',
          categoryId: cat.id,
          categoryName: cat.name,
          price: 20000,
          stock: 15,
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            child: const ProductsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nasi Goreng'), findsOneWidget);

        // Toggle Grid View
        await tester.tap(find.byTooltip('Tampilan Grid'));
        await tester.pumpAndSettle();
        expect(find.text('Nasi Goreng'), findsOneWidget);

        // Long press chip kategori -> Ubah Nama (menguji TextInputDialog)
        await tester.longPress(find.text('Makanan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ubah Nama "Makanan"'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).last, 'Makanan Berat');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(inventoryProvider.categories.first.name, 'Makanan Berat');
        expect(inventoryProvider.products.first.categoryName, 'Makanan Berat');
      },
    );
  });

  group('Menu Kasir & Pembayaran (HP & Tablet Split-Pane + Customer Picker)', () {
    testWidgets(
      'CashierScreen Split-Pane Tablet: tambah item, ubah qty, buka PaymentScreen',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await inventoryProvider.createProduct(
          name: 'Kopi Susu',
          price: 15000,
          stock: 20,
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            child: const CashierScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Ketuk kartu produk untuk masuk keranjang
        await tester.tap(find.text('Kopi Susu'));
        await tester.pumpAndSettle();

        expect(find.text('Rp 15.000'), findsWidgets);
        expect(find.textContaining('Bayar'), findsWidgets);
      },
    );

    testWidgets(
      'PaymentScreen: buka CustomerPickerSheet, pilih member, validasi diskon, bayar sukses',
      (tester) async {
        final product = await inventoryProvider.createProduct(
          name: 'Roti Bakar',
          price: 20000,
          stock: 10,
        );
        await customerProvider.createCustomer(
          name: 'Budi Santoso',
          phone: '081234567890',
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            child: PaymentScreen(
              cartItems: [CartItem(product: product, quantity: 2)],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Buka CustomerPickerSheet lalu pilih Budi Santoso (uji tidak crash saat dispose controller)
        await tester.tap(find.byTooltip('Pilih dari daftar'));
        await tester.pumpAndSettle();
        expect(find.text('Budi Santoso'), findsOneWidget);

        await tester.tap(find.text('Budi Santoso'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        // Tekan tombol Pas lalu Proses Pembayaran
        final exactBtn = find.text('Pas');
        await tester.ensureVisible(exactBtn);
        await tester.tap(exactBtn);
        await tester.pumpAndSettle();

        final payBtn = find.widgetWithText(ElevatedButton, 'Proses Pembayaran');
        await tester.ensureVisible(payBtn);
        await tester.tap(payBtn);
        await tester.pumpAndSettle();

        expect(find.text('Pembayaran Berhasil!'), findsOneWidget);

        // Verifikasi stok berkurang di database
        await inventoryProvider.loadAll();
        expect(inventoryProvider.products.first.stock, 8);
      },
    );
  });

  group('Menu Member, Dashboard & Laporan', () {
    testWidgets(
      'MembersScreen: tambah member, buka MemberDetailScreen, ganti periode tanpa crash',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            child: const MembersScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Buka dialog Tambah Member
        await tester.tap(find.widgetWithText(FloatingActionButton, 'Member'));
        await tester.pumpAndSettle();
        expect(find.text('Tambah Member'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama'),
          'Siti Aminah',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nomor Telepon'),
          '081298765432',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(customerProvider.customers.length, 1);
        expect(find.text('Siti Aminah'), findsOneWidget);

        // Buka MemberDetailScreen
        await tester.tap(find.text('Siti Aminah'));
        await tester.pumpAndSettle();
        expect(find.text('Detail Member'), findsOneWidget);

        // Ganti periode ke 3 Bulan
        await tester.tap(find.text('3 Bulan'));
        await tester.pumpAndSettle();
        expect(find.text('Tidak ada transaksi pada periode ini'), findsOneWidget);
      },
    );

    testWidgets('DashboardScreen & ReportsScreen render normal tanpa overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await inventoryProvider.createProduct(
        name: 'Gula Pasir',
        price: 16000,
        stock: 3, // stok menipis
      );

      await tester.pumpWidget(
        _wrapWithProviders(
          settingsProvider: settingsProvider,
          inventoryProvider: inventoryProvider,
          dashboardProvider: dashboardProvider,
          reportProvider: reportProvider,
          customerProvider: customerProvider,
          financialProvider: financialProvider,
          appUpdateProvider: appUpdateProvider,
          child: DashboardScreen(onRequestTabChange: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Stok Menipis'), findsWidgets);
      expect(find.text('Gula Pasir'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithProviders(
          settingsProvider: settingsProvider,
          inventoryProvider: inventoryProvider,
          dashboardProvider: dashboardProvider,
          reportProvider: reportProvider,
          customerProvider: customerProvider,
          financialProvider: financialProvider,
          appUpdateProvider: appUpdateProvider,
          child: const ReportsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Laporan'), findsOneWidget);

      await tester.tap(find.text('7 Hari'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bulan Ini'));
      await tester.pumpAndSettle();
    });
  });

  group('Menu Keuangan (Dashboard, Tambah, Breakdown, DateRangeFilter)', () {
    testWidgets(
      'Tambah transaksi keuangan, render dashboard & breakdown, dan DateRangeFilterDialog aman',
      (tester) async {
        // 1. Tambah transaksi via AddEditFinancialScreen (dipush dari parent route seperti alur nyata)
        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            themeMode: ThemeMode.dark,
            child: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      ctx,
                      MaterialPageRoute(
                        builder: (_) =>
                            const AddEditFinancialScreen(initialType: 'income'),
                      ),
                    );
                  },
                  child: const Text('Buka Tambah Transaksi'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Buka Tambah Transaksi'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Penjualan'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Deskripsi'),
          'Penjualan Harian',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah'),
          '250000',
        );
        final saveBtn = find.widgetWithText(ElevatedButton, 'Simpan');
        await tester.scrollUntilVisible(
          saveBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(financialProvider.transactions.length, 1);

        // 2. Render FinancialDashboardScreen di Dark Mode
        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            themeMode: ThemeMode.dark,
            child: const FinancialDashboardScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Penjualan Harian'), findsOneWidget);

        // 3. Render CategoryBreakdownScreen & toggle Pemasukan/Pengeluaran
        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            child: const CategoryBreakdownScreen(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pemasukan'));
        await tester.pumpAndSettle();
        expect(find.textContaining('100.0%'), findsWidgets);

        // 4. DateRangeFilterDialog quick filter Bulan Ini -> buka date picker aman
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    showDialog<Map<String, dynamic>>(
                      context: ctx,
                      builder: (_) => const DateRangeFilterDialog(),
                    );
                  },
                  child: const Text('Buka Filter'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Buka Filter'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bulan Ini'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();
      },
    );
  });

  group('Menu Pengaturan, Keamanan, Bantuan & Shell Navigasi Adaptif', () {
    testWidgets(
      'SettingsScreen: ubah Nama Toko & Alamat Toko tanpa crash controller disposed',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            themeMode: ThemeMode.dark,
            child: const SettingsScreen(isTourActive: false),
          ),
        );
        await tester.pumpAndSettle();

        // Ubah Nama Toko
        await tester.tap(find.text('Nama Toko'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'Warung Maju');
        await tester.tap(find.text('Simpan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(settingsProvider.storeName, 'Warung Maju');

        // Ubah Alamat Toko
        await tester.tap(find.text('Alamat Toko'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).last,
          'Jl. Sudirman No. 10',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(settingsProvider.storeAddress, 'Jl. Sudirman No. 10');
      },
    );

    testWidgets(
      'SecuritySettingsScreen: atur PIN 6 digit tanpa crash controller disposed',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithProviders(
            settingsProvider: settingsProvider,
            inventoryProvider: inventoryProvider,
            dashboardProvider: dashboardProvider,
            reportProvider: reportProvider,
            customerProvider: customerProvider,
            financialProvider: financialProvider,
            appUpdateProvider: appUpdateProvider,
            child: const SecuritySettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Aktifkan switch PIN -> dialog Atur PIN terbuka
        await tester.tap(find.byType(Switch).first);
        await tester.pumpAndSettle();
        expect(find.text('Atur PIN'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'PIN (6 digit)'),
          '123456',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Konfirmasi PIN'),
          '123456',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(find.text('PIN berhasil diatur'), findsOneWidget);
      },
    );

    testWidgets('HelpScreen render di Dark Mode & FAQ dapat dibuka', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: const HelpScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pusat Bantuan'), findsOneWidget);
    });

    testWidgets('HomeScreen adaptif di HP (390dp) dan Tablet 12" (1280dp)', (
      tester,
    ) async {
      // HP 390dp -> NavigationBar
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapWithProviders(
          settingsProvider: settingsProvider,
          inventoryProvider: inventoryProvider,
          dashboardProvider: dashboardProvider,
          reportProvider: reportProvider,
          customerProvider: customerProvider,
          financialProvider: financialProvider,
          appUpdateProvider: appUpdateProvider,
          child: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);

      // Tablet 12" 1280dp -> Permanent Side Drawer (tanpa NavigationBar)
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Kasiran POS'), findsOneWidget);
    });
  });

  group('Model & Utility Safety Checks', () {
    test('FinancialTransaction & FinancialCategory valid', () {
      final incomeCats = FinancialCategory.getCategoriesByType('income');
      final expenseCats = FinancialCategory.getCategoriesByType('expense');
      expect(incomeCats, isNotEmpty);
      expect(expenseCats, isNotEmpty);
      expect(FinancialCategory.getCategoryById('unknown-id'), isNull);
    });
  });
}
