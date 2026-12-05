import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kasiran/core/database/database_helper.dart';
import 'package:kasiran/core/services/app_update_service.dart';
import 'package:kasiran/core/services/receipt_printer_service.dart';
import 'package:kasiran/core/services/security_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SecurityService - Hashing PIN, Validasi Ketat & Lockout', () {
    late SecurityService securityService;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      securityService = SecurityService();
    });

    test('Validasi format PIN menolak tanda +, -, spasi, huruf, dan panjang salah', () {
      expect(securityService.validatePinFormat('123456'), isTrue);
      expect(securityService.validatePinFormat('000000'), isTrue);
      expect(securityService.validatePinFormat('+12345'), isFalse);
      expect(securityService.validatePinFormat('-12345'), isFalse);
      expect(securityService.validatePinFormat(' 12345'), isFalse);
      expect(securityService.validatePinFormat('12345'), isFalse);
      expect(securityService.validatePinFormat('1234567'), isFalse);
      expect(securityService.validatePinFormat('12345a'), isFalse);
    });

    test('PIN disimpan ter-hash (tidak plaintext) dan verifikasi bekerja akurat', () async {
      await securityService.setPin('654321');

      final prefs = await SharedPreferences.getInstance();
      // Pastikan PIN plaintext tidak pernah tersimpan di key legacy
      expect(prefs.getString('security_pin'), isNull);

      expect(await securityService.isPinEnabled(), isTrue);
      expect(await securityService.verifyPin('654321'), isTrue);
      expect(await securityService.verifyPin('111111'), isFalse);
    });

    test('Migrasi otomatis PIN legacy plaintext menjadi hash terenkripsi', () async {
      SharedPreferences.setMockInitialValues({
        'security_pin': '112233',
        'security_pin_enabled': true,
      });

      final service = SecurityService();
      expect(await service.verifyPin('112233'), isTrue);

      final prefs = await SharedPreferences.getInstance();
      // Setelah migrasi, plaintext legacy wajib terhapus
      expect(prefs.getString('security_pin'), isNull);
    });

    test('Lockout aktif setelah 5 kali percobaan PIN salah berturut-turut', () async {
      await securityService.setPin('998877');

      for (int i = 1; i <= 4; i++) {
        final res = await securityService.verifyPinDetailed('000000');
        expect(res.isValid, isFalse);
        expect(res.isLockedOut, isFalse);
        expect(res.failedAttempts, i);
      }

      // Percobaan ke-5 memicu penguncian 30 detik
      final fifth = await securityService.verifyPinDetailed('000000');
      expect(fifth.isValid, isFalse);
      expect(fifth.isLockedOut, isTrue);
      expect(fifth.remainingLockoutSeconds, greaterThanOrEqualTo(25));

      // Meski PIN benar dimasukkan saat terkunci, tetap ditolak sampai lockout habis
      final lockedAttempt = await securityService.verifyPinDetailed('998877');
      expect(lockedAttempt.isValid, isFalse);
      expect(lockedAttempt.isLockedOut, isTrue);
    });
  });

  group('AppUpdateService - Perbandingan Versi & Parsing Play Store', () {
    test('compareVersions dan isNewerVersion menangani semver dan build suffix', () {
      expect(AppUpdateService.isNewerVersion('1.0.2', '1.0.1'), isTrue);
      expect(AppUpdateService.isNewerVersion('1.10.0', '1.2.9'), isTrue);
      expect(AppUpdateService.isNewerVersion('2.0.0', '1.9.9+12'), isTrue);
      expect(AppUpdateService.isNewerVersion('1.0.1', '1.0.1+5'), isFalse);
      expect(AppUpdateService.isNewerVersion('1.0.0', '1.0.1'), isFalse);
    });

    test('parsePlayStoreVersion mengekstrak versi terbaru dari HTML Play Store', () {
      const samplePlayHtml = '...some data... [[["1.2.5"]], ...';
      expect(AppUpdateService.parsePlayStoreVersion(samplePlayHtml), '1.2.5');

      const sampleJsonLd = '{"softwareVersion": "2.1.0"}';
      expect(AppUpdateService.parsePlayStoreVersion(sampleJsonLd), '2.1.0');

      expect(AppUpdateService.parsePlayStoreVersion('<html>no version</html>'), isNull);
    });

    test('checkForUpdate melewati Play Core & HTTP Play Store secara default pada mode debug', () async {
      int httpCallCount = 0;
      final mockClient = MockClient((request) async {
        httpCallCount++;
        return http.Response('[[["9.9.9"]]]', 200);
      });

      final service = AppUpdateService(httpClient: mockClient);
      final info = await service.checkForUpdate();

      expect(info.updateRequired, isFalse);
      expect(httpCallCount, 0);
    });

    test('checkForUpdate mendeteksi versi baru saat enableUpdateCheck diaktifkan', () async {
      SharedPreferences.setMockInitialValues({});
      int httpCallCount = 0;
      final mockClient = MockClient((request) async {
        httpCallCount++;
        return http.Response('...[[["9.9.9"]]]...', 200);
      });

      final service = AppUpdateService(
        httpClient: mockClient,
        enableUpdateCheck: true,
      );
      final info = await service.checkForUpdate();

      expect(httpCallCount, 1);
      expect(info.updateRequired, isTrue);
      expect(info.latestVersion, '9.9.9');
    });
  });

  group('DatabaseHelper - Single-Flight Initialization Guard', () {
    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    tearDown(() async {
      await DatabaseHelper.instance.close();
      DatabaseHelper.resetTestDatabase();
    });

    test('Pemanggilan database secara paralel hanya mengeksekusi inisialisasi tepat 1 kali', () async {
      DatabaseHelper.resetTestDatabase();
      int initCount = 0;
      final gate = Completer<void>();

      DatabaseHelper.setInitDatabaseOverrideForTest(() async {
        initCount++;
        await gate.future;
        return await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      });

      // Panggil database 5 kali secara bersamaan sebelum inisialisasi selesai
      final futures = List.generate(5, (_) => DatabaseHelper.instance.database);
      gate.complete();
      final dbs = await Future.wait(futures);

      expect(initCount, 1);
      for (final db in dbs) {
        expect(identical(db, dbs.first), isTrue);
      }
    });

    test('Inisialisasi yang gagal mereset future agar pemanggilan berikutnya bisa mencoba ulang', () async {
      DatabaseHelper.resetTestDatabase();
      int attempt = 0;

      DatabaseHelper.setInitDatabaseOverrideForTest(() async {
        attempt++;
        if (attempt == 1) {
          throw StateError('Simulasi gagal membuka DB');
        }
        return await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      });

      await expectLater(DatabaseHelper.instance.database, throwsStateError);
      final db = await DatabaseHelper.instance.database;

      expect(attempt, 2);
      expect(db.isOpen, isTrue);
    });
  });

  group('ReceiptPrinterService - Lebar 58mm & 80mm', () {
    test('formatLeftRight menyesuaikan lebar kolom 32 (58mm) dan 48 (80mm)', () {
      final line58 = ReceiptPrinterService.formatLeftRight(
        'TOTAL',
        'Rp 150.000',
        width: 32,
      );
      expect(line58.length, 32);

      final line80 = ReceiptPrinterService.formatLeftRight(
        'TOTAL',
        'Rp 150.000',
        width: 48,
      );
      expect(line80.length, 48);
    });
  });
}
