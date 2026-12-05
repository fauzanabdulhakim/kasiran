import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kasiran/core/database/database_helper.dart';
import 'package:kasiran/core/models/customer.dart';
import 'package:kasiran/core/providers/customer_provider.dart';
import 'package:kasiran/core/services/customer_service.dart';
import 'package:kasiran/core/services/product_service.dart';
import 'package:kasiran/core/services/transaction_service.dart';
import 'package:kasiran/core/theme/app_theme.dart';
import 'package:kasiran/features/cashier/models/cart_item.dart';
import 'package:kasiran/features/cashier/screens/payment_screen.dart';
import 'package:kasiran/features/members/screens/members_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database db;
  late CustomerProvider customerProvider;

  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await databaseFactoryFfiNoIsolate.openDatabase(inMemoryDatabasePath);
    await DatabaseHelper.instance.createSchemaForTest(db);
    await DatabaseHelper.useTestDatabase(db);
    customerProvider = CustomerProvider();
  });

  tearDown(() async {
    await db.close();
    DatabaseHelper.resetTestDatabase();
  });

  group('Unit Test: Model Customer, Migrasi DB v4->v5 & Service', () {
    test('Customer.calculateDiscount akurat untuk persen, nominal tetap, dan clamp <= subtotal', () {
      final now = DateTime.now();
      final memberPercent = Customer(
        id: 'c1',
        name: 'Siti',
        discountType: Customer.discountTypePercent,
        discountValue: 10,
        createdAt: now,
        updatedAt: now,
      );
      expect(memberPercent.hasDiscount, isTrue);
      expect(memberPercent.discountLabel, '10%');
      expect(memberPercent.calculateDiscount(100000), 10000);
      expect(memberPercent.calculateDiscount(0), 0);

      final memberFixed = Customer(
        id: 'c2',
        name: 'Budi',
        discountType: Customer.discountTypeFixed,
        discountValue: 15000,
        createdAt: now,
        updatedAt: now,
      );
      expect(memberFixed.hasDiscount, isTrue);
      expect(memberFixed.discountLabel, 'Rp 15.000');
      expect(memberFixed.calculateDiscount(50000), 15000);
      // Nominal diskon melebihi subtotal harus ter-clamp ke subtotal (total tidak negatif)
      expect(memberFixed.calculateDiscount(10000), 10000);

      // Data legacy tanpa kolom discount_type / discount_value
      final legacy = Customer.fromMap({
        'id': 'c3',
        'name': 'Pelanggan Lama',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });
      expect(legacy.hasDiscount, isFalse);
      expect(legacy.calculateDiscount(75000), 0);
    });

    test('Migrasi DB v4 -> v5 menambahkan kolom diskon member secara idempoten tanpa kehilangan data', () async {
      final legacyDb = await databaseFactoryFfiNoIsolate.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      addTearDown(() async => legacyDb.close());

      // Simulasikan tabel customers versi v4 (tanpa discount_type & discount_value)
      await legacyDb.execute('''
        CREATE TABLE customers (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          phone TEXT,
          email TEXT,
          total_transactions INTEGER DEFAULT 0,
          total_spent REAL DEFAULT 0,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
      final nowStr = DateTime.now().toIso8601String();
      await legacyDb.insert('customers', {
        'id': 'legacy-cust',
        'name': 'Member Lama',
        'phone': '081234567890',
        'created_at': nowStr,
        'updated_at': nowStr,
      });

      // Jalankan upgrade v4 -> v5 dua kali untuk membuktikan idempotensi
      await DatabaseHelper.instance.upgradeSchemaForTest(legacyDb, 4, 5);
      await DatabaseHelper.instance.upgradeSchemaForTest(legacyDb, 4, 5);

      final rows = await legacyDb.query('customers');
      expect(rows.length, 1);
      final parsed = Customer.fromMap(rows.first);
      expect(parsed.name, 'Member Lama');
      expect(parsed.discountType, Customer.discountTypePercent);
      expect(parsed.discountValue, 0);
    });

    test('CustomerService memvalidasi potongan negatif & persen > 100%', () async {
      final service = CustomerService();
      await expectLater(
        service.createCustomer(
          name: 'Invalid Negatif',
          discountType: Customer.discountTypeFixed,
          discountValue: -5000,
        ),
        throwsArgumentError,
      );
      await expectLater(
        service.createCustomer(
          name: 'Invalid Persen',
          discountType: Customer.discountTypePercent,
          discountValue: 120,
        ),
        throwsArgumentError,
      );

      final created = await service.createCustomer(
        name: 'Member VIP',
        phone: '081299998888',
        discountType: Customer.discountTypePercent,
        discountValue: 15,
      );
      final fetched = await service.getCustomerById(created.id);
      expect(fetched, isNotNull);
      expect(fetched!.discountType, Customer.discountTypePercent);
      expect(fetched.discountValue, 15);
    });
  });

  group('Widget Test E2E: Pengaturan Diskon Member & Checkout Otomatis/Manual', () {
    void setPhoneViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(384, 832);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    testWidgets(
      'MembersScreen: Tambah member dengan potongan 10% lalu edit ke nominal Rp 5.000',
      (tester) async {
        setPhoneViewport(tester);

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: customerProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              home: const MembersScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tambah member baru dengan diskon 10%
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama'),
          'Andi Tetap',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nomor Telepon'),
          '081234567890',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Persentase Diskon Member'),
          '10',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.text('Andi Tetap'), findsOneWidget);
        expect(find.text('Diskon 10%'), findsOneWidget);

        // Edit member untuk menyesuaikan potongan menjadi Nominal Rp 5.000
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Nominal (Rp)'));
        await tester.pumpAndSettle();
        final nominalField =
            find.widgetWithText(TextFormField, 'Nominal Potongan Member');
        await tester.enterText(nominalField, '5000');
        await tester.pumpAndSettle();
        // Pastikan teks input otomatis terformat ribuan bertitik
        expect(
          tester.widget<TextFormField>(nominalField).controller?.text,
          '5.000',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.text('Diskon Rp 5.000'), findsOneWidget);
        final saved = await CustomerService().getAllCustomers();
        expect(saved.single.discountType, Customer.discountTypeFixed);
        expect(saved.single.discountValue, 5000);

        // Buka Edit lagi untuk memastikan nilai awal nominal tampil terformat ('5.000')
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextFormField>(
                find.widgetWithText(TextFormField, 'Nominal Potongan Member'),
              )
              .controller
              ?.text,
          '5.000',
        );
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'PaymentScreen: Pilih Member menerapkan potongan otomatis tanpa input manual & non-member bisa input manual',
      (tester) async {
        setPhoneViewport(tester);

        final productService = ProductService();
        final product = await productService.createProduct(
          name: 'Kopi Arabika 250g',
          price: 50000,
          stock: 10,
        );

        final customerService = CustomerService();
        final vipMember = await customerService.createCustomer(
          name: 'Rina Member VIP',
          phone: '081355556666',
          discountType: Customer.discountTypePercent,
          discountValue: 10,
        );

        final cart = [CartItem(product: product, quantity: 2)]; // Subtotal Rp 100.000

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: PaymentScreen(cartItems: cart),
          ),
        );
        await tester.pumpAndSettle();

        // Awalnya label badge adalah Member & input potongan manual tersedia
        expect(find.text('Member'), findsOneWidget);
        expect(find.text('Pelanggan Biasa'), findsNothing);
        expect(find.text('Nominal (Rp)'), findsOneWidget);
        expect(find.text('Persen (%)'), findsOneWidget);

        // Pilih Member dari daftar picker
        await tester.tap(find.byTooltip('Pilih dari daftar'));
        await tester.pumpAndSettle();
        expect(find.text('Rina Member VIP'), findsOneWidget);
        expect(find.text('Diskon 10%'), findsOneWidget);

        await tester.tap(find.text('Rina Member VIP'));
        await tester.pumpAndSettle();

        // Potongan otomatis Rp 10.000 langsung diterapkan!
        expect(find.text('Member'), findsOneWidget);
        expect(find.text('Potongan Member (10%)'), findsOneWidget);
        expect(find.text('-Rp 10.000'), findsAtLeastNWidgets(1));
        expect(find.text('Rp 90.000'), findsOneWidget);
        // Tidak perlu input manual saat member berdiskon aktif
        expect(find.text('Nominal (Rp)'), findsNothing);

        // Hapus pilihan member -> potongan otomatis ter-reset & input manual muncul kembali
        await tester.tap(find.byTooltip('Hapus pelanggan'));
        await tester.pumpAndSettle();
        expect(find.text('Member'), findsOneWidget);
        expect(find.text('Nominal (Rp)'), findsOneWidget);
        expect(find.text('Potongan Member (10%)'), findsNothing);

        // Uji potongan manual persen 20% untuk Pelanggan Biasa (Rp 20.000 -> Total Rp 80.000)
        await tester.tap(find.text('Persen (%)'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, '0').first,
          '20',
        );
        await tester.pumpAndSettle();
        expect(find.text('-Rp 20.000'), findsOneWidget);
        expect(find.text('Rp 80.000'), findsOneWidget);

        // Pilih kembali Member VIP -> potongan manual dibersihkan & diskon member 10% (Rp 10.000) berlaku
        await tester.tap(find.byTooltip('Pilih dari daftar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rina Member VIP'));
        await tester.pumpAndSettle();
        expect(find.text('Rp 90.000'), findsOneWidget);

        // Bayar Pas & Proses Pembayaran
        await tester.ensureVisible(find.text('Pas'));
        await tester.tap(find.text('Pas'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Proses Pembayaran'));
        await tester.tap(find.text('Proses Pembayaran'));
        await tester.pumpAndSettle();

        // Verifikasi transaksi tersimpan di SQLite dengan diskon member Rp 10.000 & total Rp 90.000
        final txList = await TransactionService().getAllTransactions();
        expect(txList.length, 1);
        expect(txList.first.customerId, vipMember.id);
        expect(txList.first.subtotal, 100000);
        expect(txList.first.discount, 10000);
        expect(txList.first.total, 90000);
      },
    );
  });
}
