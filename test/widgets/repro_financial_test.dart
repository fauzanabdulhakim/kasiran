import 'dart:io';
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
import 'package:kasiran/core/services/financial_service.dart';
import 'package:kasiran/core/services/security_service.dart';
import 'package:kasiran/core/theme/app_theme.dart';
import 'package:kasiran/features/financial/screens/financial_dashboard_screen.dart';
import 'package:kasiran/features/home/screens/home_screen.dart';
import 'package:kasiran/features/settings/screens/settings_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database testDb;
  late SettingsProvider settingsProvider;
  late InventoryProvider inventoryProvider;
  late DashboardProvider dashboardProvider;
  late ReportProvider reportProvider;
  late CustomerProvider customerProvider;
  late FinancialProvider financialProvider;
  late AppUpdateProvider appUpdateProvider;

  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'first_launch': false,
      'show_dashboard': true,
      'show_products': true,
      'show_reports': true,
      'show_members': true,
      'show_financial': true,
    });
    testDb = await databaseFactoryFfiNoIsolate.openDatabase(inMemoryDatabasePath);
    await DatabaseHelper.instance.createSchemaForTest(testDb);
    await DatabaseHelper.useTestDatabase(testDb);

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
    await testDb.close();
    DatabaseHelper.resetTestDatabase();
  });

  Widget buildApp(Widget home, {ThemeMode themeMode = ThemeMode.light}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsProvider),
        ChangeNotifierProvider.value(value: appUpdateProvider),
        ChangeNotifierProvider.value(value: inventoryProvider),
        ChangeNotifierProvider.value(value: dashboardProvider),
        ChangeNotifierProvider.value(value: reportProvider),
        ChangeNotifierProvider.value(value: customerProvider),
        ChangeNotifierProvider.value(value: financialProvider),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: home,
      ),
    );
  }

  void setPhoneViewport(
    WidgetTester tester, {
    double textScale = 1.0,
  }) {
    tester.view.physicalSize = const Size(384, 832);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  testWidgets(
    'Regresi Keuangan 1: Buka dari HomeScreen Lainnya + Filter + Breakdown + Tambah di SM A346E (384x832)',
    (tester) async {
      setPhoneViewport(tester);

      final fs = FinancialService();
      final now = DateTime.now();
      await fs.addTransaction(
        FinancialTransaction(
          id: 'fin-1',
          type: 'income',
          category: 'sales',
          amount: 250000,
          description: 'Penjualan Harian',
          date: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await fs.addTransaction(
        FinancialTransaction(
          id: 'fin-2',
          type: 'expense',
          category: 'purchase',
          amount: 100000,
          description: 'Belanja Bahan Baku',
          date: now,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(buildApp(const HomeScreen()));
      await tester.pumpAndSettle();

      // Tap Lainnya -> Keuangan
      await tester.tap(find.text('Lainnya'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keuangan'));
      await tester.pumpAndSettle();

      expect(find.text('Laba/Rugi'), findsOneWidget);
      expect(find.text('Penjualan Harian'), findsOneWidget);

      // Uji filter periode (Hari Ini) -> tombol Reset dan Tambah tetap dalam layar tanpa overflow
      await tester.tap(find.byTooltip('Filter Periode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hari Ini'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(find.text('Reset'), findsOneWidget);

      // Uji Menu Aksi -> Breakdown
      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Breakdown'));
      await tester.pumpAndSettle();
      expect(find.text('Breakdown Kategori'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // Uji tombol Tambah transaksi (harus berada di dalam viewport & dapat diklik)
      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Transaksi'), findsOneWidget);
    },
  );

  testWidgets(
    'Regresi Keuangan 2: Font besar 1.25x + nominal ratusan juta + Dark Mode di SM A346E bebas overflow',
    (tester) async {
      setPhoneViewport(tester, textScale: 1.25);

      final fs = FinancialService();
      final now = DateTime.now();
      await fs.addTransaction(
        FinancialTransaction(
          id: 'fin-big',
          type: 'income',
          category: 'sales',
          amount: 125000000,
          description: 'Penjualan Grosir Bulanan Sangat Panjang Sekali',
          date: now,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        buildApp(const FinancialDashboardScreen(), themeMode: ThemeMode.dark),
      );
      await tester.pumpAndSettle();

      // Aktifkan filter periode agar tombol Reset muncul bersama Tambah
      await tester.tap(find.byTooltip('Filter Periode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bulan Ini'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Reset'), findsOneWidget);
      expect(find.text('Tambah'), findsOneWidget);
    },
  );

  testWidgets(
    'Regresi Keuangan 3: Buka Keuangan saat PIN aktif & masukkan 6 digit PIN berhasil tanpa error',
    (tester) async {
      setPhoneViewport(tester);

      await tester.runAsync(() async {
        final security = SecurityService();
        await security.setPin('123456');
      });

      await tester.pumpWidget(buildApp(const HomeScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lainnya'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keuangan'));
      await tester.pumpAndSettle();

      expect(find.text('Akses Keuangan'), findsOneWidget);

      // Masukkan 6 digit PIN pada TextField yang memiliki layout valid (bukan Offstage)
      await tester.enterText(find.byType(TextField), '123456');
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();

      expect(find.text('Laba/Rugi'), findsOneWidget);
    },
  );

  test(
    'Regresi Keuangan 4: FinancialTransaction.fromMap defensif & SecurityService tahan PlatformException',
    () async {
      final tx = FinancialTransaction.fromMap({
        'id': 'legacy-1',
        'type': 'income',
        'category': 'sales',
        'amount': null,
        'description': null,
        'date': 'invalid-date',
        'notes': null,
        'createdAt': null,
        'updatedAt': null,
      });
      expect(tx.amount, 0.0);
      expect(tx.description, '');

      // Simulasikan KeyStore Android corrupt (BadPaddingException) pada flutter_secure_storage
      const channel =
          MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'Exception encountered',
          message: 'javax.crypto.BadPaddingException',
        );
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final security = SecurityService();
      await security.setPin('654321');
      final verified = await security.verifyPin('654321');
      expect(verified, isTrue);
    },
  );

  test(
    'Regresi Keuangan 5: Kategori tidak dikenal bebas StateError & tabel hilang pulih otomatis',
    () async {
      // Pastikan kategori legacy/custom mengembalikan null tanpa exception
      expect(FinancialCategory.getCategoryById('legacy_unknown_cat'), isNull);
      expect(FinancialCategory.getCategoryById('sales')?.name, 'Penjualan');

      // Simulasikan tabel financial_transactions hilang akibat upgrade/restore parsial
      await testDb.execute('DROP TABLE IF EXISTS financial_transactions');

      final fs = FinancialService();
      final list = await fs.getAllTransactions();
      final summary = await fs.getSummary();
      final byCat = await fs.getSummaryByCategory();
      final monthly = await fs.getMonthlySummary(DateTime.now().year);

      expect(list, isEmpty);
      expect(summary.transactionCount, 0);
      expect(summary.profit, 0.0);
      expect(byCat, isEmpty);
      expect(monthly.length, 12);
    },
  );

  testWidgets(
    'Regresi Keuangan 6: Buka Keuangan dari Pengaturan (Dark Mode + kategori custom) bebas error',
    (tester) async {
      setPhoneViewport(tester);

      final fs = FinancialService();
      final now = DateTime.now();
      await fs.addTransaction(
        FinancialTransaction(
          id: 'fin-custom-cat',
          type: 'expense',
          category: 'kategori_lama_tak_dikenal',
          amount: 45000,
          description: 'Pengeluaran Lain Legacy',
          date: now,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        buildApp(const SettingsScreen(), themeMode: ThemeMode.dark),
      );
      await tester.pumpAndSettle();

      // Scroll ke item Tampilkan Keuangan lalu tap
      final target = find.text('Tampilkan Keuangan');
      await tester.scrollUntilVisible(target, 250);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();

      expect(find.text('Laba/Rugi'), findsOneWidget);
      expect(find.text('Pengeluaran Lain Legacy'), findsOneWidget);
      expect(find.text('kategori_lama_tak_dikenal'), findsOneWidget);
    },
  );

  test(
    'Regresi Keuangan 7: Default PIN pengguna baru nonaktif & AndroidManifest nonaktifkan Predictive Back',
    () async {
      // Pengguna baru: PIN wajib nonaktif secara default agar harus diaktifkan manual di Pengaturan
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final security = SecurityService();
      expect(await security.isPinEnabled(), isFalse);
      expect(await security.isBiometricEnabled(), isFalse);

      // Cegah regresi bug Flutter 3.44 + Android 16/17 PredictiveBackEvent.fromMap RangeError (EDGE_NONE=2)
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(
        manifest.contains('android:enableOnBackInvokedCallback="false"'),
        isTrue,
      );
    },
  );
}
