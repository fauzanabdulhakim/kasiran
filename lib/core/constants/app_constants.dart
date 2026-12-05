/// Konstanta aplikasi
class AppConstants {
  // Informasi Aplikasi
  static const String appName = 'Kasiran POS';
  static const String appVersion = '1.3.0';
  static const String playStorePackageId = 'com.zantech.kasiran';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.zantech.kasiran&pcampaignid=web_share';
  // Kontak dukungan (data dummy/placeholder untuk repositori publik; ganti sesuai kebutuhan produksi)
  static const String supportEmail = 'support@example.com';
  static const String supportUrl =
      'https://github.com/fauzanabdulhakim/kasiran/issues';

  // Database
  static const String dbName = 'kasiran_pos.db';
  static const int dbVersion =
      5; // v5: tambah kolom discount_type & discount_value pada customers

  // Tipe Printer Thermal
  static const String printer58mm = '58mm';
  static const String printer80mm = '80mm';

  // Mode Tema
  static const String themeLight = 'light';
  static const String themeDark = 'dark';

  // Kunci SharedPreferences (hanya untuk data non-sensitif)
  static const String keyThemeMode = 'theme_mode';
  static const String keyStoreName = 'store_name';
  static const String keyStoreAddress = 'store_address';
  static const String keyStoreLogo = 'store_logo';
  static const String keyPrinterType = 'printer_type';
  static const String keyBusinessMode = 'business_mode';
  static const String keyFirstLaunch = 'first_launch';
  static const String keyKeepScreenOn = 'keep_screen_on';

  // Mode Bisnis
  static const String businessModeGeneral = 'general';
  static const String businessModeFood = 'food_beverage';
  static const String businessModeRetail = 'retail';
  static const String businessModeFashion = 'fashion';
  static const String businessModeElectronics = 'electronics';

  // Format Tanggal
  static const String dateFormat = 'dd/MM/yyyy';
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm';
  static const String timeFormat = 'HH:mm';

  // Paginasi
  static const int defaultPageSize = 20;

  // Ambang Batas Peringatan Stok Rendah (seragam di seluruh aplikasi)
  static const int lowStockThreshold = 10;
}
