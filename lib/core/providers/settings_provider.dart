import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../constants/app_constants.dart';
import '../models/settings.dart';
import '../services/settings_service.dart';

/// Provider MVVM untuk mengelola pengaturan aplikasi & preferensi lokal
class SettingsProvider with ChangeNotifier {
  final SettingsService _settingsService = SettingsService();

  Settings? _settings;
  bool _isLoading = false;
  bool _isInitialized = false;

  // Flag visibilitas tab (disimpan di SharedPreferences)
  bool _showDashboard = true;
  bool _showProducts = true;
  bool _showFinancial = true;
  bool _showReports = true;
  bool _showMembers = true;
  bool _keepScreenOn = false;

  Settings? get settings => _settings;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get showDashboard => _showDashboard;
  bool get showProducts => _showProducts;
  bool get showFinancial => _showFinancial;
  bool get showReports => _showReports;
  bool get showMembers => _showMembers;
  bool get keepScreenOn => _keepScreenOn;

  String get themeMode => _settings?.themeMode ?? 'light';
  String get printerType => _settings?.printerType ?? '58mm';
  String get businessMode => _settings?.businessMode ?? 'general';
  String? get storeName => _settings?.storeName;
  String? get storeAddress => _settings?.storeAddress;

  // Inisialisasi Provider (dipanggil saat SplashScreen warmup atau HomeScreen)
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _settings = await _settingsService.getSettings();
      final prefs = await SharedPreferences.getInstance();
      _showDashboard = prefs.getBool('tab_show_dashboard') ?? true;
      _showProducts = prefs.getBool('tab_show_products') ?? true;
      _showFinancial = prefs.getBool('tab_show_financial') ?? true;
      _showReports = prefs.getBool('tab_show_reports') ?? true;
      _showMembers = prefs.getBool('tab_show_members') ?? true;
      _keepScreenOn = prefs.getBool(AppConstants.keyKeepScreenOn) ?? false;
      await _applyWakelock(_keepScreenOn);
      _isInitialized = true;
    } catch (e) {
      debugPrint('Error initializing settings: $e');
    }
    notifyListeners();
  }

  Future<void> _applyWakelock(bool enable) async {
    try {
      if (enable) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // Abaikan pada environment test/platform tanpa dukungan wakelock
    }
  }

  /// Ubah preferensi layar tetap menyala (opsional agar hemat baterai)
  Future<void> setKeepScreenOn(bool enabled) async {
    _keepScreenOn = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.keyKeepScreenOn, enabled);
    await _applyWakelock(enabled);
    notifyListeners();
  }

  // Load Settings (untuk refresh manual)
  Future<void> loadSettings() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _settings = await _settingsService.getSettings();
    } catch (e) {
      debugPrint('Error loading settings: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update Store Info
  Future<void> updateStoreInfo({
    String? storeName,
    String? storeAddress,
    String? storeLogo,
  }) async {
    try {
      await _settingsService.updateStoreInfo(
        storeName: storeName,
        storeAddress: storeAddress,
        storeLogo: storeLogo,
      );
      await loadSettings();
    } catch (e) {
      debugPrint('Error updating store info: $e');
      rethrow;
    }
  }

  // Update Theme Mode
  Future<void> updateThemeMode(String mode) async {
    try {
      await _settingsService.updateThemeMode(mode);
      _settings = _settings?.copyWith(themeMode: mode);
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating theme mode: $e');
      rethrow;
    }
  }

  // Update Printer Type
  Future<void> updatePrinterType(String type) async {
    try {
      await _settingsService.updatePrinterType(type);
      _settings = _settings?.copyWith(printerType: type);
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating printer type: $e');
      rethrow;
    }
  }

  // Update Business Mode
  Future<void> updateBusinessMode(String mode) async {
    try {
      await _settingsService.updateBusinessMode(mode);
      _settings = _settings?.copyWith(businessMode: mode);
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating business mode: $e');
      rethrow;
    }
  }

  // Toggle Theme
  Future<void> toggleTheme() async {
    final newMode = themeMode == 'light' ? 'dark' : 'light';
    await updateThemeMode(newMode);
  }

  // Update Tab Visibility
  Future<void> setTabVisibility({
    bool? dashboard,
    bool? products,
    bool? financial,
    bool? reports,
    bool? members,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (dashboard != null) {
      _showDashboard = dashboard;
      await prefs.setBool('tab_show_dashboard', dashboard);
    }
    if (products != null) {
      _showProducts = products;
      await prefs.setBool('tab_show_products', products);
    }
    if (financial != null) {
      _showFinancial = financial;
      await prefs.setBool('tab_show_financial', financial);
    }
    if (reports != null) {
      _showReports = reports;
      await prefs.setBool('tab_show_reports', reports);
    }
    if (members != null) {
      _showMembers = members;
      await prefs.setBool('tab_show_members', members);
    }
    notifyListeners();
  }
}
