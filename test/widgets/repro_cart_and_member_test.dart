import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kasiran/core/database/database_helper.dart';
import 'package:kasiran/core/providers/app_update_provider.dart';
import 'package:kasiran/core/providers/customer_provider.dart';
import 'package:kasiran/core/providers/dashboard_provider.dart';
import 'package:kasiran/core/providers/financial_provider.dart';
import 'package:kasiran/core/providers/inventory_provider.dart';
import 'package:kasiran/core/providers/report_provider.dart';
import 'package:kasiran/core/providers/settings_provider.dart';
import 'package:kasiran/core/theme/app_theme.dart';
import 'package:kasiran/features/cashier/screens/cashier_screen.dart';
import 'package:kasiran/features/home/screens/home_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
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
    SharedPreferences.setMockInitialValues({});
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

  Widget buildApp(Widget home) {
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
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: home,
      ),
    );
  }

  testWidgets(
    'Regresi 1: Keranjang CashierScreen di HP (384x832 & 320x568) bebas bottom overflow, detail & qty sinkron',
    (tester) async {
      // Ukuran persis Samsung SM A346E (384x832 dp)
      tester.view.physicalSize = const Size(384, 832);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await inventoryProvider.createProduct(
        name: 'Es Kopi Susu',
        price: 18000,
        stock: 20,
      );

      await tester.pumpWidget(buildApp(const CashierScreen()));
      await tester.pumpAndSettle();

      // Ketuk produk untuk masuk keranjang
      await tester.tap(find.text('Es Kopi Susu'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('1 item • Lihat Keranjang'), findsOneWidget);
      expect(find.text('Rp 18.000'), findsWidgets);

      // Ketuk bar keranjang untuk membuka Modal Bottom Sheet detail keranjang
      await tester.tap(find.text('1 item • Lihat Keranjang'));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang'), findsOneWidget);

      // Tambah qty (+) di dalam sheet -> total jadi Rp 36.000
      await tester.tap(find.byTooltip('Tambah jumlah'));
      await tester.pumpAndSettle();
      expect(find.text('Bayar • Rp 36.000'), findsOneWidget);

      // Kurangi qty (-) -> total kembali Rp 18.000
      await tester.tap(find.byTooltip('Kurangi jumlah'));
      await tester.pumpAndSettle();
      expect(find.text('Bayar • Rp 18.000'), findsOneWidget);

      // Tekan Bayar dari dalam sheet -> masuk PaymentScreen
      await tester.tap(find.text('Bayar • Rp 18.000'));
      await tester.pumpAndSettle();
      expect(find.text('Pembayaran'), findsOneWidget);

      // Uji ulang pada HP kecil ekstrem 320x568
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Regresi 2: Buka tab Member via Lainnya di HomeScreen HP (384x832), CRUD penuh tanpa tombol Kembali palsu / force close',
    (tester) async {
      tester.view.physicalSize = const Size(384, 832);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await settingsProvider.setTabVisibility(members: true);
      await tester.pumpWidget(buildApp(const HomeScreen()));
      await tester.pumpAndSettle();

      // Buka menu Lainnya -> Member
      await tester.tap(find.text('Lainnya'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Member'));
      await tester.pumpAndSettle();

      expect(find.text('Member'), findsWidgets);
      // Tab Member utama di HomeScreen TIDAK boleh menampilkan tombol Kembali palsu
      expect(find.byTooltip('Kembali'), findsNothing);

      // Tambah member baru -> verifikasi tidak ada crash & tidak ada tombol kembali palsu saat/sesudah dialog
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Member'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama'),
        'Rina Kartika',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nomor Telepon'),
        '081355556666',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Kembali'), findsNothing);
      expect(find.text('Rina Kartika'), findsOneWidget);

      // Cari member (debounce 250ms)
      await tester.enterText(
        find.byType(TextField).first,
        'Rina',
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Rina Kartika'), findsOneWidget);

      // Buka detail member lalu kembali
      await tester.tap(find.text('Rina Kartika'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Member'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Rina Kartika'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
