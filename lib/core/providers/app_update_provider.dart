import 'package:flutter/foundation.dart';
import '../services/app_update_service.dart';

/// Provider MVVM untuk mengelola status pembaruan wajib (Force Update Play Store)
class AppUpdateProvider with ChangeNotifier {
  final AppUpdateService _updateService;

  AppUpdateInfo? _updateInfo;
  bool _isChecking = false;
  bool _isActionInProgress = false;
  String? _errorMessage;

  AppUpdateProvider({AppUpdateService? updateService})
      : _updateService = updateService ?? AppUpdateService();

  AppUpdateInfo? get updateInfo => _updateInfo;
  bool get isChecking => _isChecking;
  bool get isActionInProgress => _isActionInProgress;
  bool get isUpdateRequired => _updateInfo?.updateRequired ?? false;
  String? get errorMessage => _errorMessage;

  /// Cek ketersediaan versi baru di Google Play Store
  Future<AppUpdateInfo?> checkForUpdate({bool silent = false}) async {
    if (_isChecking) return _updateInfo;
    _isChecking = true;
    _errorMessage = null;
    if (!silent) notifyListeners();

    try {
      _updateInfo = await _updateService.checkForUpdate();
      return _updateInfo;
    } catch (e) {
      _errorMessage = e.toString();
      return _updateInfo;
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }

  /// Eksekusi pembaruan: coba Play Core Immediate Update dulu, lalu buka tautan Play Store
  Future<bool> startUpdate() async {
    if (_isActionInProgress) return false;
    _isActionInProgress = true;
    notifyListeners();

    try {
      if (_updateInfo?.canUsePlayCoreImmediate == true) {
        final success = await _updateService.triggerImmediatePlayUpdate();
        if (success) {
          await checkForUpdate(silent: true);
          return true;
        }
      }
      return await _updateService.openPlayStore();
    } finally {
      _isActionInProgress = false;
      notifyListeners();
    }
  }

  /// Tutup aplikasi secara paksa jika pengguna menolak update wajib
  Future<void> declineUpdateAndCloseApp() async {
    await _updateService.closeApplication();
  }
}
