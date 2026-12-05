import 'package:flutter_test/flutter_test.dart';
import 'package:kasiran/core/models/settings.dart';

/// Unit test untuk model Settings
void main() {
  group('Settings Model Tests', () {
    late Settings testSettings;
    late DateTime testDate;

    setUp(() {
      testDate = DateTime(2024, 1, 1, 12, 0, 0);
      testSettings = Settings(
        id: 'default',
        storeName: 'Toko Sejahtera',
        storeAddress: 'Jl. Merdeka No. 123, Jakarta',
        storeLogo: 'base64EncodedLogoString',
        themeMode: 'dark',
        printerType: '80mm',
        googleAccountId: 'google-account-123',
        lastSync: testDate,
        businessMode: 'retail',
      );
    });

    group('Constructor Tests', () {
      test('harus membuat Settings dengan nilai yang benar', () {
        expect(testSettings.id, 'default');
        expect(testSettings.storeName, 'Toko Sejahtera');
        expect(testSettings.storeAddress, 'Jl. Merdeka No. 123, Jakarta');
        expect(testSettings.storeLogo, 'base64EncodedLogoString');
        expect(testSettings.themeMode, 'dark');
        expect(testSettings.printerType, '80mm');
        expect(testSettings.googleAccountId, 'google-account-123');
        expect(testSettings.lastSync, testDate);
        expect(testSettings.businessMode, 'retail');
      });

      test('harus membuat Settings dengan nilai default', () {
        final settings = Settings();

        expect(settings.id, 'default');
        expect(settings.storeName, isNull);
        expect(settings.storeAddress, isNull);
        expect(settings.storeLogo, isNull);
        expect(settings.themeMode, 'light');
        expect(settings.printerType, '58mm');
        expect(settings.googleAccountId, isNull);
        expect(settings.lastSync, isNull);
        expect(settings.businessMode, 'general');
      });
    });

    group('fromMap Tests', () {
      test('harus mengkonversi Map ke Settings dengan benar', () {
        final map = {
          'id': 'default',
          'store_name': 'Toko Sejahtera',
          'store_address': 'Jl. Merdeka No. 123, Jakarta',
          'store_logo': 'base64EncodedLogoString',
          'theme_mode': 'dark',
          'printer_type': '80mm',
          'google_account_id': 'google-account-123',
          'last_sync': '2024-01-01T12:00:00.000',
          'business_mode': 'retail',
        };

        final settings = Settings.fromMap(map);

        expect(settings.id, 'default');
        expect(settings.storeName, 'Toko Sejahtera');
        expect(settings.storeAddress, 'Jl. Merdeka No. 123, Jakarta');
        expect(settings.storeLogo, 'base64EncodedLogoString');
        expect(settings.themeMode, 'dark');
        expect(settings.printerType, '80mm');
        expect(settings.googleAccountId, 'google-account-123');
        expect(settings.lastSync?.year, 2024);
        expect(settings.businessMode, 'retail');
      });

      test('harus menangani nilai null dengan benar', () {
        final map = {
          'id': null,
          'store_name': null,
          'store_address': null,
          'store_logo': null,
          'theme_mode': null,
          'printer_type': null,
          'google_account_id': null,
          'last_sync': null,
          'business_mode': null,
        };

        final settings = Settings.fromMap(map);

        expect(settings.id, 'default');
        expect(settings.storeName, isNull);
        expect(settings.storeAddress, isNull);
        expect(settings.storeLogo, isNull);
        expect(settings.themeMode, 'light');
        expect(settings.printerType, '58mm');
        expect(settings.googleAccountId, isNull);
        expect(settings.lastSync, isNull);
        expect(settings.businessMode, 'general');
      });

      test('harus menangani map kosong', () {
        final map = <String, dynamic>{};

        final settings = Settings.fromMap(map);

        expect(settings.id, 'default');
        expect(settings.themeMode, 'light');
        expect(settings.printerType, '58mm');
        expect(settings.businessMode, 'general');
      });
    });

    group('toMap Tests', () {
      test('harus mengkonversi Settings ke Map dengan benar', () {
        final map = testSettings.toMap();

        expect(map['id'], 'default');
        expect(map['store_name'], 'Toko Sejahtera');
        expect(map['store_address'], 'Jl. Merdeka No. 123, Jakarta');
        expect(map['store_logo'], 'base64EncodedLogoString');
        expect(map['theme_mode'], 'dark');
        expect(map['printer_type'], '80mm');
        expect(map['google_account_id'], 'google-account-123');
        expect(map['last_sync'], testDate.toIso8601String());
        expect(map['business_mode'], 'retail');
      });

      test('harus menangani lastSync null', () {
        final settings = Settings();
        final map = settings.toMap();

        expect(map['last_sync'], isNull);
      });

      test('roundtrip fromMap -> toMap -> fromMap harus konsisten', () {
        final map1 = testSettings.toMap();
        final settings2 = Settings.fromMap(map1);
        final map2 = settings2.toMap();

        expect(map1['id'], map2['id']);
        expect(map1['store_name'], map2['store_name']);
        expect(map1['theme_mode'], map2['theme_mode']);
        expect(map1['printer_type'], map2['printer_type']);
        expect(map1['business_mode'], map2['business_mode']);
      });
    });

    group('copyWith Tests', () {
      test('harus membuat salinan dengan nilai yang diubah', () {
        final updatedSettings = testSettings.copyWith(
          storeName: 'Toko Baru',
          themeMode: 'light',
          printerType: '58mm',
        );

        expect(updatedSettings.storeName, 'Toko Baru');
        expect(updatedSettings.themeMode, 'light');
        expect(updatedSettings.printerType, '58mm');
        // Nilai yang tidak diubah harus tetap sama
        expect(updatedSettings.id, testSettings.id);
        expect(updatedSettings.storeAddress, testSettings.storeAddress);
        expect(updatedSettings.businessMode, testSettings.businessMode);
      });

      test('harus membuat salinan identik jika tidak ada perubahan', () {
        final copiedSettings = testSettings.copyWith();

        expect(copiedSettings.id, testSettings.id);
        expect(copiedSettings.storeName, testSettings.storeName);
        expect(copiedSettings.themeMode, testSettings.themeMode);
      });

      test('harus bisa mengubah semua properti', () {
        final newDate = DateTime(2024, 6, 15);
        final updatedSettings = testSettings.copyWith(
          id: 'custom',
          storeName: 'New Store',
          storeAddress: 'New Address',
          storeLogo: 'newLogo',
          themeMode: 'light',
          printerType: '58mm',
          googleAccountId: 'new-google-id',
          lastSync: newDate,
          businessMode: 'fnb',
        );

        expect(updatedSettings.id, 'custom');
        expect(updatedSettings.storeName, 'New Store');
        expect(updatedSettings.storeAddress, 'New Address');
        expect(updatedSettings.storeLogo, 'newLogo');
        expect(updatedSettings.themeMode, 'light');
        expect(updatedSettings.printerType, '58mm');
        expect(updatedSettings.googleAccountId, 'new-google-id');
        expect(updatedSettings.lastSync, newDate);
        expect(updatedSettings.businessMode, 'fnb');
      });
    });

    group('toString Tests', () {
      test('harus mengembalikan string yang benar', () {
        final str = testSettings.toString();
        expect(str.contains('Toko Sejahtera'), true);
        expect(str.contains('dark'), true);
        expect(str.contains('retail'), true);
      });
    });

    group('ThemeMode Validation', () {
      test('harus menerima tema light', () {
        final settings = Settings(themeMode: 'light');
        expect(settings.themeMode, 'light');
      });

      test('harus menerima tema dark', () {
        final settings = Settings(themeMode: 'dark');
        expect(settings.themeMode, 'dark');
      });
    });

    group('PrinterType Validation', () {
      test('harus menerima printer 58mm', () {
        final settings = Settings(printerType: '58mm');
        expect(settings.printerType, '58mm');
      });

      test('harus menerima printer 80mm', () {
        final settings = Settings(printerType: '80mm');
        expect(settings.printerType, '80mm');
      });
    });

    group('BusinessMode Validation', () {
      test('harus menerima mode general', () {
        final settings = Settings(businessMode: 'general');
        expect(settings.businessMode, 'general');
      });

      test('harus menerima mode retail', () {
        final settings = Settings(businessMode: 'retail');
        expect(settings.businessMode, 'retail');
      });

      test('harus menerima mode fnb', () {
        final settings = Settings(businessMode: 'fnb');
        expect(settings.businessMode, 'fnb');
      });
    });
  });
}
