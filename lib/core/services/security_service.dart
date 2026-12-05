import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hasil verifikasi PIN termasuk informasi penguncian sementara (rate limiting)
class PinVerificationResult {
  final bool isValid;
  final bool isLockedOut;
  final int remainingLockoutSeconds;
  final int failedAttempts;
  final int maxAttemptsBeforeLockout;

  const PinVerificationResult({
    required this.isValid,
    this.isLockedOut = false,
    this.remainingLockoutSeconds = 0,
    this.failedAttempts = 0,
    this.maxAttemptsBeforeLockout = SecurityService.maxFailedAttempts,
  });
}

/// Service untuk mengelola keamanan PIN (salted hash terenkripsi) dan Biometrik
class SecurityService {
  static const String _keyPinEnabled = 'security_pin_enabled';
  static const String _legacyKeyPin = 'security_pin';
  static const String _secureKeyPinHash = 'kasiran_security_pin_hash_v2';
  static const String _keyBiometricEnabled = 'security_biometric_enabled';
  static const String _keyFailedAttempts = 'security_pin_failed_attempts';
  static const String _keyLockoutUntilMs = 'security_pin_lockout_until_ms';
  static const String _keyLockoutCycles = 'security_pin_lockout_cycles';

  static const int maxFailedAttempts = 5;
  static const int _baseLockoutSeconds = 30;
  static const int _maxLockoutSeconds = 900; // Maksimal 15 menit
  static const int _hashIterations = 12000;

  static final RegExp _pinRegex = RegExp(r'^\d{6}$');

  final LocalAuthentication _localAuth;
  final FlutterSecureStorage _secureStorage;

  SecurityService({
    LocalAuthentication? localAuth,
    FlutterSecureStorage? secureStorage,
  })  : _localAuth = localAuth ?? LocalAuthentication(),
        _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  /// Membuat salt acak kriptografis 16 byte (base64)
  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Menghitung hash PIN dengan salt dan iterasi HMAC-SHA256 (tahan rainbow table & brute-force)
  String _hashPin(String pin, String salt) {
    final keyBytes = utf8.encode('$salt:kasiran_pin_v2');
    final hmac = Hmac(sha256, keyBytes);
    List<int> digest = hmac.convert(utf8.encode(pin)).bytes;
    for (int i = 1; i < _hashIterations; i++) {
      digest = hmac.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  /// Perbandingan string konstan untuk mencegah timing attack
  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Migrasi otomatis PIN plaintext lama di SharedPreferences ke FlutterSecureStorage ter-hash
  Future<void> _migrateLegacyPinIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final legacyPin = prefs.getString(_legacyKeyPin);
    if (legacyPin == null || legacyPin.isEmpty) return;

    try {
      final salt = _generateSalt();
      final hash = _hashPin(legacyPin, salt);
      await _writeSecureHash('$salt\$$hash');
      await prefs.remove(_legacyKeyPin);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal migrasi PIN legacy ke SecureStorage: $e');
      }
    }
  }

  Future<void> _writeSecureHash(String payload) async {
    try {
      await _secureStorage.write(key: _secureKeyPinHash, value: payload);
      return;
    } on MissingPluginException {
      // Fallback untuk lingkungan unit test tanpa plugin native
    } on PlatformException {
      // Pulihkan KeyStore Android yang rusak/tidak sinkron (mis. BadPaddingException)
      try {
        await _secureStorage.deleteAll();
        await _secureStorage.write(key: _secureKeyPinHash, value: payload);
        return;
      } catch (_) {
        // Fallback terakhir ke SharedPreferences ter-hash agar aplikasi tidak force close
      }
    } catch (_) {
      // Fallback aman bila storage terenkripsi perangkat tidak tersedia
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_secureKeyPinHash, payload);
  }

  Future<String?> _readSecureHash() async {
    try {
      final secureVal = await _secureStorage.read(key: _secureKeyPinHash);
      if (secureVal != null) return secureVal;
    } on MissingPluginException {
      // Fallback untuk lingkungan unit test tanpa plugin native
    } on PlatformException {
      // Bersihkan entry KeyStore yang korup agar tidak berulang melempar exception
      try {
        await _secureStorage.delete(key: _secureKeyPinHash);
      } catch (_) {}
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_secureKeyPinHash);
  }

  Future<void> _deleteSecureHash() async {
    try {
      await _secureStorage.delete(key: _secureKeyPinHash);
    } on MissingPluginException {
      // Abaikan pada unit test
    } on PlatformException {
      try {
        await _secureStorage.deleteAll();
      } catch (_) {}
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_secureKeyPinHash);
  }

  /// Cek apakah PIN sudah diatur (default pengguna baru selalu nonaktif / false)
  Future<bool> isPinEnabled() async {
    await _migrateLegacyPinIfNeeded();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyPinEnabled) ?? false;
  }

  /// Cek apakah Biometrik sudah diaktifkan
  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyBiometricEnabled) ?? false;
  }

  /// Atur PIN baru (wajib 6 digit numerik murni)
  Future<void> setPin(String pin) async {
    if (!validatePinFormat(pin)) {
      throw ArgumentError('PIN harus terdiri dari tepat 6 digit angka.');
    }

    final salt = _generateSalt();
    final hash = _hashPin(pin, salt);
    await _writeSecureHash('$salt\$$hash');

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyKeyPin);
    await prefs.setBool(_keyPinEnabled, true);
    await _resetLockoutState(prefs);
  }

  /// Mendapatkan sisa detik penguncian akibat terlalu banyak percobaan PIN salah
  Future<int> getRemainingLockoutSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    final lockoutUntilMs = prefs.getInt(_keyLockoutUntilMs) ?? 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (lockoutUntilMs <= nowMs) {
      return 0;
    }
    return ((lockoutUntilMs - nowMs) / 1000).ceil();
  }

  /// Verifikasi PIN dengan dukungan rate-limiting / lockout eksponensial
  Future<PinVerificationResult> verifyPinDetailed(String pin) async {
    await _migrateLegacyPinIfNeeded();
    final prefs = await SharedPreferences.getInstance();

    final remainingLockout = await getRemainingLockoutSeconds();
    if (remainingLockout > 0) {
      return PinVerificationResult(
        isValid: false,
        isLockedOut: true,
        remainingLockoutSeconds: remainingLockout,
        failedAttempts: prefs.getInt(_keyFailedAttempts) ?? maxFailedAttempts,
      );
    }

    if (!validatePinFormat(pin)) {
      return _recordFailedAttempt(prefs);
    }

    final stored = await _readSecureHash();
    if (stored == null || !stored.contains('\$')) {
      return const PinVerificationResult(isValid: false);
    }

    final parts = stored.split('\$');
    if (parts.length != 2) {
      return const PinVerificationResult(isValid: false);
    }

    final salt = parts[0];
    final expectedHash = parts[1];
    final computedHash = _hashPin(pin, salt);

    if (_constantTimeEquals(computedHash, expectedHash)) {
      await _resetLockoutState(prefs);
      return const PinVerificationResult(isValid: true);
    }

    return _recordFailedAttempt(prefs);
  }

  /// Verifikasi PIN sederhana (boolean) untuk kompatibilitas pemanggil lama
  Future<bool> verifyPin(String pin) async {
    final result = await verifyPinDetailed(pin);
    return result.isValid;
  }

  Future<PinVerificationResult> _recordFailedAttempt(
    SharedPreferences prefs,
  ) async {
    final failedAttempts = (prefs.getInt(_keyFailedAttempts) ?? 0) + 1;

    if (failedAttempts >= maxFailedAttempts) {
      final cycles = (prefs.getInt(_keyLockoutCycles) ?? 0) + 1;
      final multiplier = 1 << (cycles - 1).clamp(0, 6);
      final lockoutSeconds =
          (_baseLockoutSeconds * multiplier).clamp(_baseLockoutSeconds, _maxLockoutSeconds);
      final lockoutUntilMs =
          DateTime.now().millisecondsSinceEpoch + (lockoutSeconds * 1000);

      await prefs.setInt(_keyFailedAttempts, 0);
      await prefs.setInt(_keyLockoutCycles, cycles);
      await prefs.setInt(_keyLockoutUntilMs, lockoutUntilMs);

      return PinVerificationResult(
        isValid: false,
        isLockedOut: true,
        remainingLockoutSeconds: lockoutSeconds,
        failedAttempts: maxFailedAttempts,
      );
    }

    await prefs.setInt(_keyFailedAttempts, failedAttempts);
    return PinVerificationResult(
      isValid: false,
      isLockedOut: false,
      failedAttempts: failedAttempts,
    );
  }

  Future<void> _resetLockoutState(SharedPreferences prefs) async {
    await prefs.remove(_keyFailedAttempts);
    await prefs.remove(_keyLockoutUntilMs);
    await prefs.remove(_keyLockoutCycles);
  }

  /// Nonaktifkan PIN beserta biometrik
  Future<void> disablePin() async {
    await _deleteSecureHash();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyKeyPin);
    await prefs.setBool(_keyPinEnabled, false);
    await prefs.setBool(_keyBiometricEnabled, false);
    await _resetLockoutState(prefs);
  }

  /// Aktifkan Biometrik (memerlukan PIN aktif terlebih dahulu)
  Future<void> enableBiometric() async {
    final pinEnabled = await isPinEnabled();
    if (!pinEnabled) {
      throw Exception('PIN harus diaktifkan terlebih dahulu');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBiometricEnabled, true);
  }

  /// Nonaktifkan Biometrik
  Future<void> disableBiometric() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBiometricEnabled, false);
  }

  /// Cek apakah perangkat mendukung biometrik
  Future<bool> canCheckBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Cek apakah perangkat mendukung autentikasi lokal
  Future<bool> isDeviceSupported() async {
    try {
      return await _localAuth.isDeviceSupported();
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Dapatkan jenis biometrik yang terdaftar di perangkat
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } on PlatformException {
      return <BiometricType>[];
    } catch (_) {
      return <BiometricType>[];
    }
  }

  /// Autentikasi menggunakan biometrik (API local_auth v3+)
  Future<bool> authenticateWithBiometrics({
    required String reason,
  }) async {
    try {
      final canCheck = await canCheckBiometrics();
      if (!canCheck) return false;

      return await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Validasi format PIN ketat (tepat 6 digit angka ASCII 0-9)
  bool validatePinFormat(String pin) {
    return _pinRegex.hasMatch(pin);
  }
}
