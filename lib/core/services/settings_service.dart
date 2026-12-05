import '../database/database_helper.dart';
import '../models/settings.dart';
import '../utils/text_formatter.dart';

/// Service untuk mengelola pengaturan aplikasi
class SettingsService {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  // Get Settings
  Future<Settings> getSettings() async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'settings',
      where: 'id = ?',
      whereArgs: ['default'],
      limit: 1,
    );

    if (maps.isEmpty) {
      // Create default settings if not exists
      final defaultSettings = Settings();
      await db.insert('settings', defaultSettings.toMap());
      return defaultSettings;
    }

    return Settings.fromMap(maps.first);
  }

  // Update Settings
  Future<int> updateSettings(Settings settings) async {
    final db = await _dbHelper.database;

    return await db.update(
      'settings',
      settings.toMap(),
      where: 'id = ?',
      whereArgs: ['default'],
    );
  }

  static const Set<String> _allowedFields = {
    'store_name',
    'store_address',
    'store_logo',
    'theme_mode',
    'printer_type',
    'google_account_id',
    'last_sync',
    'business_mode',
  };

  // Update specific field dengan allowlist kolom untuk mencegah manipulasi kolom ilegal
  Future<int> updateField(String field, dynamic value) async {
    if (!_allowedFields.contains(field)) {
      throw ArgumentError('Kolom pengaturan tidak diizinkan: $field');
    }
    final db = await _dbHelper.database;

    return await db.update(
      'settings',
      {field: value},
      where: 'id = ?',
      whereArgs: ['default'],
    );
  }

  // Update Store Info
  Future<int> updateStoreInfo({
    String? storeName,
    String? storeAddress,
    String? storeLogo,
  }) async {
    final settings = await getSettings();
    
    final updatedSettings = settings.copyWith(
      storeName: storeName != null ? TextFormatter.capitalizeWords(storeName) : null,
      storeAddress: storeAddress != null ? TextFormatter.capitalizeWords(storeAddress) : null,
      storeLogo: storeLogo,
    );

    return await updateSettings(updatedSettings);
  }

  // Update Theme Mode
  Future<int> updateThemeMode(String themeMode) async {
    return await updateField('theme_mode', themeMode);
  }

  // Update Printer Type
  Future<int> updatePrinterType(String printerType) async {
    return await updateField('printer_type', printerType);
  }

  // Update Business Mode
  Future<int> updateBusinessMode(String businessMode) async {
    return await updateField('business_mode', businessMode);
  }

  // Update Google Account
  Future<int> updateGoogleAccount(String? googleAccountId) async {
    return await updateField('google_account_id', googleAccountId);
  }

  // Update Last Sync
  Future<int> updateLastSync() async {
    return await updateField('last_sync', DateTime.now().toIso8601String());
  }
}
