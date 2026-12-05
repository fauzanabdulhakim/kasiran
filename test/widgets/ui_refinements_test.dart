import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kasiran/core/database/database_helper.dart';
import 'package:kasiran/core/models/financial_transaction.dart';
import 'package:kasiran/core/models/product.dart';
import 'package:kasiran/core/models/transaction.dart' as model;
import 'package:kasiran/core/providers/app_update_provider.dart';
import 'package:kasiran/core/providers/customer_provider.dart';
import 'package:kasiran/core/providers/dashboard_provider.dart';
import 'package:kasiran/core/providers/financial_provider.dart';
import 'package:kasiran/core/providers/inventory_provider.dart';
import 'package:kasiran/core/providers/report_provider.dart';
import 'package:kasiran/core/providers/settings_provider.dart';
import 'package:kasiran/core/services/financial_service.dart';
import 'package:kasiran/core/services/product_service.dart';
import 'package:kasiran/core/services/transaction_service.dart';
import 'package:kasiran/core/theme/app_theme.dart';
import 'package:kasiran/core/utils/currency_input_formatter.dart';
import 'package:kasiran/features/cashier/models/cart_item.dart';
import 'package:kasiran/features/cashier/screens/payment_screen.dart';
import 'package:kasiran/features/cashier/screens/payment_success_screen.dart';
import 'package:kasiran/features/dashboard/screens/dashboard_screen.dart';
import 'package:kasiran/features/financial/screens/add_edit_financial_screen.dart';
import 'package:kasiran/features/financial/widgets/export_preview_dialog.dart';
import 'package:kasiran/features/home/screens/home_screen.dart';
import 'package:kasiran/features/members/screens/members_screen.dart';
import 'package:kasiran/features/products/screens/products_screen.dart';
import 'package:kasiran/features/reports/screens/reports_screen.dart';
import 'package:kasiran/features/reports/widgets/transaction_detail_dialog.dart';
import 'package:kasiran/features/settings/screens/printer_connection_screen.dart';
import 'package:kasiran/features/settings/screens/settings_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database db;
  late SettingsProvider settingsProvider;
  late DashboardProvider dashboardProvider;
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
    dashboardProvider = DashboardProvider();
    financialProvider = FinancialProvider();
    appUpdateProvider = AppUpdateProvider();
  });

  tearDown(() async {
    await db.close();
    DatabaseHelper.resetTestDatabase();
  });

  group('Unit Test: ThousandsSeparatorInputFormatter', () {
    test('Memformat angka ribuan dengan titik secara akurat dan parse balik ke double', () {
      final formatter = ThousandsSeparatorInputFormatter();

      TextEditingValue apply(String input) => formatter.formatEditUpdate(
            TextEditingValue.empty,
            TextEditingValue(
              text: input,
              selection: TextSelection.collapsed(offset: input.length),
            ),
          );

      expect(apply('1000').text, '1.000');
      expect(apply('2500').text, '2.500');
      expect(apply('1500000').text, '1.500.000');
      expect(apply('00500').text, '500');
      expect(ThousandsSeparatorInputFormatter.parseToDouble('2.500'), 2500.0);
      expect(
        ThousandsSeparatorInputFormatter.parseToDouble('1.500.000'),
        1500000.0,
      );
      expect(ThousandsSeparatorInputFormatter.formatNumber(125000), '125.000');
    });
  });

  group('Widget Test: Format Uang, Dashboard Detail Transaksi, dan Pilih Jenis Usaha', () {
    void setPhoneViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(384, 832);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    testWidgets(
      'AddEditFinancialScreen: Field Jumlah memformat 2.500 otomatis & simpan akurat ke SQLite',
      (tester) async {
        setPhoneViewport(tester);

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: financialProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) => const AddEditFinancialScreen(),
                        ),
                      );
                    },
                    child: const Text('Buka Form'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Buka Form'));
        await tester.pumpAndSettle();

        // Pilih kategori Pemasukan -> Penjualan
        await tester.tap(find.text('Penjualan'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Deskripsi'),
          'Penjualan Kopi',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah'),
          '2500',
        );
        await tester.pumpAndSettle();

        // Pastikan tampilan sudah terformat menjadi 2.500
        expect(find.text('2.500'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Simpan'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        final saved = await FinancialService().getAllTransactions();
        expect(saved.length, 1);
        expect(saved.first.amount, 2500.0);

        // Uji mode Edit juga memuat format ribuan 125.000
        final now = DateTime.now();
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: financialProvider,
            child: MaterialApp(
              key: const ValueKey('edit_app'),
              theme: AppTheme.lightTheme,
              home: AddEditFinancialScreen(
                transaction: FinancialTransaction(
                  id: 'tx-edit',
                  type: 'income',
                  category: 'sales',
                  amount: 125000,
                  description: 'Edit Nominal',
                  date: now,
                  createdAt: now,
                  updatedAt: now,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('125.000'), findsOneWidget);
      },
    );

    testWidgets(
      'DashboardScreen: Tampilkan jumlah transaksi sejajar Transaksi Terbaru & klik item buka Detail Transaksi tanpa ikon',
      (tester) async {
        setPhoneViewport(tester);

        final product = await ProductService().createProduct(
          name: 'Teh Tarik',
          price: 12000,
          stock: 20,
        );
        final tx = await TransactionService().createTransaction(
          items: [
            model.TransactionItem(
              id: 'item-1',
              transactionId: '',
              productId: product.id,
              productName: product.name,
              quantity: 2,
              price: product.price,
            ),
          ],
          paymentAmount: 25000,
          customerName: 'Dina',
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: dashboardProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: DashboardScreen(onRequestTabChange: (_) {}),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Jumlah transaksi tampil sejajar dengan Transaksi Terbaru
        expect(find.text('Transaksi Terbaru'), findsOneWidget);
        expect(find.text('1 transaksi'), findsOneWidget);

        // Klik item transaksi terbaru -> buka TransactionDetailDialog
        await tester.tap(find.text(tx.transactionId));
        await tester.pumpAndSettle();

        final dialogFinder = find.byType(TransactionDetailDialog);
        expect(dialogFinder, findsOneWidget);
        expect(find.text('Detail Transaksi'), findsOneWidget);
        expect(find.text('Cetak Struk'), findsOneWidget);
        expect(find.text('Tutup'), findsOneWidget);

        // Seluruh ikon dan tombol X pada TransactionDetailDialog harus tidak ada
        expect(
          find.descendant(of: dialogFinder, matching: find.byType(Icon)),
          findsNothing,
        );
        expect(
          find.descendant(of: dialogFinder, matching: find.byType(IconButton)),
          findsNothing,
        );

        // Tombol Tutup menutup dialog
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();
        expect(dialogFinder, findsNothing);
      },
    );

    testWidgets(
      'SettingsScreen: Menu Mode Bisnis dan Jenis Usaha sudah dihilangkan',
      (tester) async {
        setPhoneViewport(tester);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: appUpdateProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SettingsScreen(isTourActive: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Informasi Toko'), findsOneWidget);
        expect(find.text('Tampilan'), findsOneWidget);
        expect(find.text('Mode Bisnis'), findsNothing);
        expect(find.text('Jenis Usaha'), findsNothing);
      },
    );

    testWidgets(
      'ReportsScreen: Tab tanpa ikon centang, kartu Periode Laporan dihapus, ikon Pilih Tanggal sejajar di kanan Bulan Ini',
      (tester) async {
        setPhoneViewport(tester);

        expect(AppTheme.lightTheme.chipTheme.showCheckmark, isFalse);
        expect(AppTheme.darkTheme.chipTheme.showCheckmark, isFalse);

        final reportProvider = ReportProvider();
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: reportProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReportsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Kartu Periode Laporan dan teks Pilih Tanggal sudah dihapus
        expect(find.text('Periode Laporan'), findsNothing);
        expect(find.text('Pilih Tanggal'), findsNothing);

        // Semua ChoiceChip pada ReportsScreen tidak menampilkan centang aktif
        for (final widget in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip))) {
          expect(widget.showCheckmark, isFalse);
        }

        // Ikon kalender Pilih Tanggal sejajar di sebelah kanan baris tab periode (sebelah kanan Bulan Ini)
        final bulanIniRect = tester.getRect(find.text('Bulan Ini'));
        final tabScrollRect = tester.getRect(find.byType(SingleChildScrollView).first);
        final dateBtnRect = tester.getRect(find.byTooltip('Pilih Tanggal'));
        expect(dateBtnRect.left, greaterThanOrEqualTo(tabScrollRect.right));
        expect((dateBtnRect.center.dy - bulanIniRect.center.dy).abs(), lessThan(16));
      },
    );

    testWidgets(
      'ExportPreviewDialog: Lihat CSV tampilkan Preview CSV internal & Buka Folder memanggil channel Download',
      (tester) async {
        setPhoneViewport(tester);

        late Directory tempDir;
        late File csvFile;
        await tester.runAsync(() async {
          tempDir = await Directory.systemTemp.createTemp('kasiran_csv_test_');
          csvFile = File('${tempDir.path}/laporan_test.csv');
          await csvFile.writeAsString(
            'LAPORAN KEUANGAN KASIRAN POS\n"Tanggal","Tipe","Deskripsi","Jumlah"\n"29 Nov 2026","Pemasukan","Penjualan Harian",50000\n',
          );
        });
        addTearDown(() async {
          try {
            if (tempDir.existsSync()) {
              tempDir.deleteSync(recursive: true);
            }
          } catch (_) {}
        });

        final calledMethods = <String>[];
        const exportChannel = MethodChannel('kasiran/export');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(exportChannel, (call) async {
          calledMethods.add(call.method);
          if (call.method == 'saveToDownloads') {
            return {
              'saved': true,
              'displayPath': 'Download/KasiranPOS/laporan_test.csv',
              'uri': 'content://downloads/1',
            };
          }
          if (call.method == 'openDownloadsFolder') {
            return true;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(exportChannel, null);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ExportPreviewDialog(
                file: csvFile,
                fileType: 'csv',
                displayLocation: 'Download/KasiranPOS/laporan_test.csv',
                savedToDownloads: false,
              ),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pumpAndSettle();

        expect(find.text('Download/KasiranPOS/laporan_test.csv'), findsOneWidget);

        // Uji Buka Folder -> menyimpan ke Downloads dan membuka folder Downloads
        await tester.tap(find.text('Buka Folder'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pumpAndSettle();
        expect(calledMethods, contains('saveToDownloads'));
        expect(calledMethods, contains('openDownloadsFolder'));

        // Uji Lihat CSV -> membuka layar Preview CSV internal
        await tester.tap(find.text('Lihat'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pumpAndSettle();
        expect(find.text('Preview CSV'), findsOneWidget);
        expect(find.text('Penjualan Harian'), findsOneWidget);
      },
    );

    testWidgets(
      'PrinterConnectionScreen: Tombol Pindai Baru dihapus dan digabung ke Muat Ulang',
      (tester) async {
        setPhoneViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const PrinterConnectionScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Pindai Baru'), findsNothing);
        expect(find.byTooltip('Muat Ulang'), findsOneWidget);
      },
    );

    testWidgets(
      'MembersScreen: 4 tab periode tampil dalam 1 baris sejajar & Member default aktif di menu Lainnya HomeScreen',
      (tester) async {
        setPhoneViewport(tester);

        // Default showMembers harus aktif (true)
        expect(settingsProvider.showMembers, isTrue);

        // Uji HomeScreen -> Lainnya langsung menampilkan menu Member secara default
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: appUpdateProvider),
              ChangeNotifierProvider(create: (_) => InventoryProvider()),
              ChangeNotifierProvider.value(value: dashboardProvider),
              ChangeNotifierProvider(create: (_) => ReportProvider()),
              ChangeNotifierProvider(create: (_) => CustomerProvider()),
              ChangeNotifierProvider.value(value: financialProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lainnya'));
        await tester.pumpAndSettle();
        expect(find.text('Member'), findsOneWidget);

        // Buka halaman Member -> cek 4 tab periode berada pada 1 baris sejajar
        await tester.tap(find.text('Member'));
        await tester.pumpAndSettle();
        expect(find.byType(MembersScreen), findsOneWidget);

        final r1 = tester.getRect(find.text('1 Bulan'));
        final r3 = tester.getRect(find.text('3 Bulan'));
        final r6 = tester.getRect(find.text('6 Bulan'));
        final r12 = tester.getRect(find.text('1 Tahun'));
        expect((r1.center.dy - r3.center.dy).abs(), lessThan(4));
        expect((r1.center.dy - r6.center.dy).abs(), lessThan(4));
        expect((r1.center.dy - r12.center.dy).abs(), lessThan(4));
      },
    );

    testWidgets(
      'PaymentSuccessScreen: Tombol Cetak Struk dan Selesai tidak menampilkan ikon',
      (tester) async {
        setPhoneViewport(tester);

        final tx = model.Transaction(
          id: 'tx-1',
          transactionId: 'TRX-001',
          subtotal: 50000,
          discount: 0,
          total: 50000,
          paymentAmount: 50000,
          changeAmount: 0,
          timestamp: DateTime.now(),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PaymentSuccessScreen(transaction: tx),
          ),
        );
        await tester.pumpAndSettle();

        final printBtn = find.widgetWithText(OutlinedButton, 'Cetak Struk');
        final doneBtn = find.widgetWithText(ElevatedButton, 'Selesai');
        expect(printBtn, findsOneWidget);
        expect(doneBtn, findsOneWidget);
        expect(
          find.descendant(of: printBtn, matching: find.byType(Icon)),
          findsNothing,
        );
        expect(
          find.descendant(of: doneBtn, matching: find.byType(Icon)),
          findsNothing,
        );
      },
    );

    testWidgets(
      'AddEditFinancialScreen: Daftar kategori tanpa ikon/emoji & tersusun rapi dalam grid sejajar',
      (tester) async {
        setPhoneViewport(tester);

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: financialProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AddEditFinancialScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Pastikan tidak ada emoji ikon kategori Pemasukan maupun Pengeluaran
        for (final cat in FinancialCategory.incomeCategories) {
          expect(find.text(cat.name), findsOneWidget);
          expect(find.text(cat.icon), findsNothing);
        }

        // Baris 1 (Penjualan & Jasa) sejajar horizontal dan memiliki lebar sama
        final rSales = tester.getRect(find.text('Penjualan'));
        final rService = tester.getRect(find.text('Jasa'));
        expect((rSales.center.dy - rService.center.dy).abs(), lessThan(4));

        // Beralih ke Pengeluaran -> semua 8 kategori tanpa emoji ikon
        await tester.tap(find.text('Pengeluaran'));
        await tester.pumpAndSettle();

        for (final cat in FinancialCategory.expenseCategories) {
          expect(find.text(cat.name), findsOneWidget);
          expect(find.text(cat.icon), findsNothing);
        }
      },
    );

    testWidgets(
      'PaymentScreen: Field Potongan Harga nominal otomatis terformat mata uang (1.000, 1.500) & total akurat',
      (tester) async {
        setPhoneViewport(tester);
        final now = DateTime.now();
        final product = Product(
          id: 'p-disc-fmt',
          name: 'Kopi Susu',
          price: 20000,
          stock: 10,
          createdAt: now,
          updatedAt: now,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PaymentScreen(
              cartItems: [CartItem(product: product, quantity: 1)],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Temukan TextField Potongan Harga (yang memiliki hintText 'Contoh: 1.500')
        final discountField = find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.hintText == 'Contoh: 1.500',
        );
        expect(discountField, findsOneWidget);

        await tester.ensureVisible(discountField);
        await tester.enterText(discountField, '1500');
        await tester.pumpAndSettle();

        final tf = tester.widget<TextField>(discountField);
        expect(tf.controller?.text, '1.500');

        // Total harus 20.000 - 1.500 = 18.500
        expect(find.text('Rp 18.500'), findsOneWidget);

        // Uji field Jumlah Pembayaran juga otomatis memformat ribuan (50000 -> 50.000)
        final paymentField = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.prefixText == 'Rp ' &&
              w.decoration?.hintText == '0',
        );
        expect(paymentField, findsOneWidget);

        await tester.ensureVisible(paymentField);
        await tester.enterText(paymentField, '50000');
        await tester.pumpAndSettle();

        final paymentTf = tester.widget<TextField>(paymentField);
        expect(paymentTf.controller?.text, '50.000');
        // Kembalian: 50.000 - 18.500 = 31.500
        expect(find.text('Rp 31.500'), findsOneWidget);
      },
    );

    testWidgets(
      'HomeScreen: Tombol kembali memunculkan dialog konfirmasi Keluar Aplikasi & menunda penutupan',
      (tester) async {
        setPhoneViewport(tester);
        bool systemPopCalled = false;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemNavigator.pop') {
            systemPopCalled = true;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: appUpdateProvider),
              ChangeNotifierProvider(create: (_) => InventoryProvider()),
              ChangeNotifierProvider.value(value: dashboardProvider),
              ChangeNotifierProvider(create: (_) => ReportProvider()),
              ChangeNotifierProvider(create: (_) => CustomerProvider()),
              ChangeNotifierProvider.value(value: financialProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Simulasikan tekan tombol back Android pada root HomeScreen
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // Dialog konfirmasi harus muncul dan aplikasi belum keluar
        expect(find.text('Keluar Aplikasi'), findsOneWidget);
        expect(
          find.text('Apakah Anda yakin ingin keluar dari Kasiran POS?'),
          findsOneWidget,
        );
        expect(systemPopCalled, isFalse);

        // Tekan Batal -> dialog tertutup, aplikasi tetap terbuka
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(find.text('Keluar Aplikasi'), findsNothing);
        expect(systemPopCalled, isFalse);

        // Tekan tombol back lagi -> pilih Keluar -> SystemNavigator.pop dipanggil
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Keluar'));
        await tester.pumpAndSettle();
        expect(systemPopCalled, isTrue);
      },
    );

    testWidgets(
      'ProductsScreen: Mode List dan Mode Grid sama-sama menampilkan badge diskon, harga asli dicoret, dan harga setelah diskon',
      (tester) async {
        setPhoneViewport(tester);

        final productService = ProductService();
        await productService.createProduct(
          name: 'Kopi Aren Spesial',
          price: 25000,
          stock: 15,
          discount: 20, // Harga akhir Rp 20.000
          categoryName: 'Minuman',
        );
        await productService.createProduct(
          name: 'Air Mineral',
          price: 5000,
          stock: 30,
          discount: 0,
        );

        final inventoryProvider = InventoryProvider();
        await inventoryProvider.loadAll();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: inventoryProvider),
              ChangeNotifierProvider.value(value: dashboardProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ProductsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Mode List (default): tampilkan badge -20%, harga asli Rp 25.000 dicoret, dan harga akhir Rp 20.000
        expect(find.text('-20%'), findsOneWidget);
        expect(find.text('Rp 25.000'), findsOneWidget);
        expect(find.text('Rp 20.000'), findsOneWidget);
        final listOriginalPrice = tester.widget<Text>(find.text('Rp 25.000'));
        expect(listOriginalPrice.style?.decoration, TextDecoration.lineThrough);
        // Produk tanpa diskon hanya tampil 1 harga (Rp 5.000)
        expect(find.text('Rp 5.000'), findsOneWidget);

        // 2. Beralih ke Mode Grid: tampilkan badge -20%, harga asli Rp 25.000 dicoret, dan harga akhir Rp 20.000
        await tester.tap(find.byTooltip('Tampilan Grid'));
        await tester.pumpAndSettle();

        expect(find.text('-20%'), findsOneWidget);
        expect(find.text('Rp 25.000'), findsOneWidget);
        expect(find.text('Rp 20.000'), findsOneWidget);
        final gridOriginalPrice = tester.widget<Text>(find.text('Rp 25.000'));
        expect(gridOriginalPrice.style?.decoration, TextDecoration.lineThrough);
      },
    );

    testWidgets(
      'SettingsScreen: Banner profil toko di atas Informasi Toko tidak lagi ditampilkan',
      (tester) async {
        setPhoneViewport(tester);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: appUpdateProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SettingsScreen(isTourActive: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pengaturan'), findsOneWidget);
        expect(find.text('Informasi Toko'), findsOneWidget);
        expect(find.text('Nama Toko'), findsOneWidget);
        // Banner toko (kartu biru dengan logo & ikon verified) sudah dihilangkan
        expect(find.byIcon(Icons.verified), findsNothing);
        expect(find.byType(Image), findsNothing);
      },
    );

    testWidgets(
      'HomeScreen Tablet: Ikon kiri atas samping Kasiran POS menggunakan logo aplikasi',
      (tester) async {
        // 1. Tablet 12"+ (Permanent Side Navigation: 1280x800)
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: appUpdateProvider),
              ChangeNotifierProvider(create: (_) => InventoryProvider()),
              ChangeNotifierProvider.value(value: dashboardProvider),
              ChangeNotifierProvider(create: (_) => ReportProvider()),
              ChangeNotifierProvider(create: (_) => CustomerProvider()),
              ChangeNotifierProvider.value(value: financialProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        bool hasAppLogo(Iterable<Image> images) {
          return images.any((img) {
            final provider = img.image is ResizeImage
                ? (img.image as ResizeImage).imageProvider
                : img.image;
            return provider is AssetImage &&
                provider.assetName == 'assets/images/logo.png';
          });
        }

        expect(find.text('Kasiran POS'), findsOneWidget);
        expect(find.byIcon(Icons.point_of_sale), findsNothing);
        expect(hasAppLogo(tester.widgetList<Image>(find.byType(Image))), isTrue);

        // 2. Tablet 7"-11" (Extended NavigationRail: 900x800)
        tester.view.physicalSize = const Size(900, 800);
        await tester.pumpAndSettle();

        expect(find.text('Kasiran POS'), findsOneWidget);
        expect(find.byIcon(Icons.point_of_sale), findsNothing);
        expect(hasAppLogo(tester.widgetList<Image>(find.byType(Image))), isTrue);
      },
    );

    testWidgets(
      'PaymentSuccessScreen: Menampilkan detail lengkap produk, diskon produk, potongan harga, pelanggan, dan rincian pembayaran',
      (tester) async {
        setPhoneViewport(tester);

        final tx = model.Transaction(
          id: 'tx-full-1',
          transactionId: 'TXN20261129001',
          subtotal: 70000, // (2 x 25.000) + (1 x 20.000)
          discount: 5000, // Potongan tambahan / member
          total: 55000, // 70.000 - 10.000 (diskon produk) - 5.000 (potongan)
          paymentAmount: 100000,
          changeAmount: 45000,
          customerId: 'cust-1',
          customerName: 'Budi Santoso',
          timestamp: DateTime(2026, 11, 29, 19, 30),
          items: [
            model.TransactionItem(
              id: 'item-1',
              transactionId: 'TXN20261129001',
              productId: 'p-1',
              productName: 'Kopi Susu Gula Aren',
              quantity: 2,
              price: 25000,
              discount: 20, // 20.000/pcs -> 40.000 (hemat 10.000)
            ),
            model.TransactionItem(
              id: 'item-2',
              transactionId: 'TXN20261129001',
              productId: 'p-2',
              productName: 'Roti Bakar Keju',
              quantity: 1,
              price: 20000,
              discount: 0, // 20.000
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PaymentSuccessScreen(transaction: tx),
          ),
        );
        await tester.pumpAndSettle();

        // Info transaksi, tanggal & waktu terpisah, serta pelanggan (tanpa label Member)
        expect(find.text('Pembayaran Berhasil!'), findsOneWidget);
        expect(find.textContaining('TXN20261129001'), findsOneWidget);
        expect(find.text('Tanggal'), findsOneWidget);
        expect(find.text('29 Nov 2026'), findsOneWidget);
        expect(find.text('Waktu'), findsOneWidget);
        expect(find.text('19:30'), findsOneWidget);
        expect(find.text('29 Nov 2026, 19:30'), findsNothing);
        expect(
          tester.getTopLeft(find.text('Waktu')).dy,
          greaterThan(tester.getTopLeft(find.text('Tanggal')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Pelanggan')).dy,
          greaterThan(tester.getTopLeft(find.text('Waktu')).dy),
        );
        expect(find.text('Pelanggan'), findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(find.text('Member'), findsNothing);

        // Daftar produk & diskon produk per item
        expect(find.text('Daftar Produk'), findsOneWidget);
        expect(find.text('3 item'), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);
        expect(find.text('Roti Bakar Keju'), findsOneWidget);
        expect(find.textContaining('Diskon 20%'), findsOneWidget);
        expect(find.text('Rp 40.000'), findsOneWidget);

        // Rincian subtotal, diskon produk, potongan harga, total, bayar, kembalian
        expect(find.text('Subtotal'), findsOneWidget);
        expect(find.text('Rp 70.000'), findsOneWidget);
        expect(find.text('Diskon Produk'), findsOneWidget);
        expect(find.text('- Rp 10.000'), findsOneWidget);
        expect(find.text('Potongan Member'), findsOneWidget);
        expect(find.text('- Rp 5.000'), findsOneWidget);
        expect(find.text('Total Pembayaran'), findsOneWidget);
        expect(find.text('Rp 55.000'), findsOneWidget);
        expect(find.text('Jumlah Bayar'), findsOneWidget);
        expect(find.text('Rp 100.000'), findsOneWidget);
        expect(find.text('Kembalian'), findsOneWidget);
        expect(find.text('Rp 45.000'), findsOneWidget);
      },
    );

    testWidgets(
      'HomeScreen Side Nav: Gaya menu aktif seragam pada Tablet 7", Tablet 10", dan Tablet 12"',
      (tester) async {
        final expectedLightIndicator =
            AppTheme.primaryColor.withValues(alpha: 0.12);
        final expectedShape = RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        );

        final railTheme = AppTheme.lightTheme.navigationRailTheme;
        expect(railTheme.indicatorColor, expectedLightIndicator);
        expect(railTheme.indicatorShape, expectedShape);
        expect(railTheme.selectedIconTheme?.color, AppTheme.primaryColor);
        expect(railTheme.selectedLabelTextStyle?.color, AppTheme.primaryColor);

        Widget buildHome() => MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: settingsProvider),
                ChangeNotifierProvider.value(value: appUpdateProvider),
                ChangeNotifierProvider(create: (_) => InventoryProvider()),
                ChangeNotifierProvider.value(value: dashboardProvider),
                ChangeNotifierProvider(create: (_) => ReportProvider()),
                ChangeNotifierProvider(create: (_) => CustomerProvider()),
                ChangeNotifierProvider.value(value: financialProvider),
              ],
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const HomeScreen(),
              ),
            );

        // 1. Tablet 7" (650dp -> NavigationRail compact)
        tester.view.physicalSize = const Size(650, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(buildHome());
        await tester.pumpAndSettle();
        final rail7 = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail7.extended, isFalse);

        // 2. Tablet 10" (960dp -> NavigationRail extended)
        tester.view.physicalSize = const Size(960, 800);
        await tester.pumpAndSettle();
        final rail10 =
            tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail10.extended, isTrue);

        // 3. Tablet 12" (1280dp -> Permanent Side Navigation dengan ListTile aktif identik)
        tester.view.physicalSize = const Size(1280, 800);
        await tester.pumpAndSettle();
        final selectedTiles = tester
            .widgetList<ListTile>(find.byType(ListTile))
            .where((tile) => tile.selected)
            .toList();
        expect(selectedTiles, isNotEmpty);
        expect(selectedTiles.first.selectedTileColor, expectedLightIndicator);
        expect(selectedTiles.first.shape, expectedShape);
      },
    );

    testWidgets(
      'ProductsScreen: Tab Semua disembunyikan saat belum ada data produk dan tampil saat produk tersedia',
      (tester) async {
        setPhoneViewport(tester);

        // Pastikan produk kosong terlebih dahulu
        final db = await DatabaseHelper().database;
        await db.delete('products');

        final inventoryProvider = InventoryProvider();
        await inventoryProvider.loadAll();
        expect(inventoryProvider.products, isEmpty);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: inventoryProvider),
              ChangeNotifierProvider.value(value: dashboardProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ProductsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Saat kosong, tab Semua tidak boleh ditampilkan
        expect(find.text('Semua'), findsNothing);
        expect(
          find.text('Belum ada produk. Tekan + untuk menambah.'),
          findsOneWidget,
        );

        // Tambahkan 1 produk -> tab Semua muncul kembali
        final productService = ProductService();
        await productService.createProduct(
          name: 'Teh Manis',
          price: 8000,
          stock: 10,
        );
        await inventoryProvider.loadAll();
        await tester.pumpAndSettle();

        expect(find.text('Semua'), findsOneWidget);
        expect(find.text('Teh Manis'), findsOneWidget);
      },
    );
  });
}
