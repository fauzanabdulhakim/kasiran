import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_constants.dart';

/// Model informasi ketersediaan pembaruan aplikasi di Google Play Store
class AppUpdateInfo {
  final String currentVersion;
  final String? latestVersion;
  final bool updateRequired;
  final bool canUsePlayCoreImmediate;
  final String storeUrl;
  final String? message;

  const AppUpdateInfo({
    required this.currentVersion,
    this.latestVersion,
    required this.updateRequired,
    this.canUsePlayCoreImmediate = false,
    this.storeUrl = AppConstants.playStoreUrl,
    this.message,
  });
}

/// Service untuk mendeteksi pembaruan versi terbaru di Google Play Store
/// dan menegakkan wajib update (Force Update) dengan penutupan aplikasi bila ditolak
class AppUpdateService {
  static const String _keyPendingMandatoryVersion = 'pending_mandatory_update_version';
  static const String _playStoreLookupUrl =
      'https://play.google.com/store/apps/details?id=${AppConstants.playStorePackageId}&hl=id&gl=ID';

  final http.Client _httpClient;
  final bool _enableUpdateCheck;

  AppUpdateService({
    http.Client? httpClient,
    bool? enableUpdateCheck,
  })  : _httpClient = httpClient ?? http.Client(),
        _enableUpdateCheck = enableUpdateCheck ?? kReleaseMode;

  /// Bandingkan dua string versi semantik (mis. "1.0.2" vs "1.0.1+5")
  /// Mengembalikan >0 jika v1 > v2, <0 jika v1 < v2, 0 jika sama
  static int compareVersions(String v1, String v2) {
    List<int> parseParts(String version) {
      final clean = version.split('+').first.split('-').first.trim();
      return clean
          .split('.')
          .map((part) => int.tryParse(part.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
          .toList();
    }

    final p1 = parseParts(v1);
    final p2 = parseParts(v2);
    final maxLen = p1.length > p2.length ? p1.length : p2.length;

    for (int i = 0; i < maxLen; i++) {
      final a = i < p1.length ? p1[i] : 0;
      final b = i < p2.length ? p2[i] : 0;
      if (a != b) return a.compareTo(b);
    }
    return 0;
  }

  /// Cek apakah latestVersion secara ketat lebih baru dari currentVersion
  static bool isNewerVersion(String latestVersion, String currentVersion) {
    return compareVersions(latestVersion, currentVersion) > 0;
  }

  /// Ekstrak versi aplikasi terbaru dari HTML halaman Google Play Store
  static String? parsePlayStoreVersion(String html) {
    // Pola utama metadata JSON halaman Google Play Store: [[["1.2.3"]]
    final patterns = <RegExp>[
      RegExp(r'\[\[\["(\d+\.\d+(?:\.\d+)*)"\]\]'),
      RegExp(r'Current Version.*?>\s*(\d+\.\d+(?:\.\d+)*)\s*<', caseSensitive: false),
      RegExp(r'Versi saat ini.*?>\s*(\d+\.\d+(?:\.\d+)*)\s*<', caseSensitive: false),
      RegExp(r'"softwareVersion"\s*:\s*"(\d+\.\d+(?:\.\d+)*)"'),
    ];

    for (final regex in patterns) {
      final match = regex.firstMatch(html);
      if (match != null && match.groupCount >= 1) {
        final candidate = match.group(1)?.trim();
        if (candidate != null && candidate.isNotEmpty) {
          return candidate;
        }
      }
    }
    return null;
  }

  /// Ambil versi aplikasi saat ini
  Future<String> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return AppConstants.appVersion;
    }
  }

  /// Cek pembaruan wajib menggunakan Google Play Core In-App Update + Play Store web fallback
  Future<AppUpdateInfo> checkForUpdate() async {
    final currentVersion = await getCurrentVersion();

    // Lewati pengecekan Play Core & HTTP scraping Play Store pada mode non-release
    // untuk mencegah noise ERROR_APP_NOT_OWNED (-10) dan beban jaringan saat debug/sideload
    if (!_enableUpdateCheck) {
      return AppUpdateInfo(
        currentVersion: currentVersion,
        latestVersion: currentVersion,
        updateRequired: false,
        storeUrl: AppConstants.playStoreUrl,
        message: 'Pengecekan pembaruan otomatis dilewati pada mode debug.',
      );
    }

    final prefs = await SharedPreferences.getInstance();

    // Bersihkan cache wajib update jika aplikasi sudah diperbarui
    final cachedRequiredVersion = prefs.getString(_keyPendingMandatoryVersion);
    if (cachedRequiredVersion != null &&
        !isNewerVersion(cachedRequiredVersion, currentVersion)) {
      await prefs.remove(_keyPendingMandatoryVersion);
    }

    bool playCoreUpdateAvailable = false;
    bool canUsePlayCoreImmediate = false;

    // 1. Cek resmi via Google Play Core In-App Update (khusus Android)
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final playInfo = await InAppUpdate.checkForUpdate()
            .timeout(const Duration(seconds: 6));
        if (playInfo.updateAvailability == UpdateAvailability.updateAvailable ||
            playInfo.updateAvailability ==
                UpdateAvailability.developerTriggeredUpdateInProgress) {
          playCoreUpdateAvailable = true;
          canUsePlayCoreImmediate = playInfo.immediateUpdateAllowed;
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('InAppUpdate Play Core tidak tersedia/dilewati: $e');
        }
      }
    }

    // 2. Cek versi terbaru langsung dari halaman resmi Google Play Store
    String? storeVersion;
    try {
      final response = await _httpClient.get(
        Uri.parse(_playStoreLookupUrl),
        headers: const {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 16) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36',
          'Accept-Language': 'id-ID,id;q=0.9,en-US;q=0.8',
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        storeVersion = parsePlayStoreVersion(response.body);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal mengecek halaman Play Store (kemungkinan offline): $e');
      }
    }

    // Evaluasi status wajib update
    if (storeVersion != null && isNewerVersion(storeVersion, currentVersion)) {
      await prefs.setString(_keyPendingMandatoryVersion, storeVersion);
      return AppUpdateInfo(
        currentVersion: currentVersion,
        latestVersion: storeVersion,
        updateRequired: true,
        canUsePlayCoreImmediate: canUsePlayCoreImmediate,
        storeUrl: AppConstants.playStoreUrl,
        message:
            'Versi terbaru ($storeVersion) tersedia di Google Play Store. Silakan perbarui aplikasi untuk melanjutkan.',
      );
    }

    if (playCoreUpdateAvailable) {
      return AppUpdateInfo(
        currentVersion: currentVersion,
        latestVersion: storeVersion,
        updateRequired: true,
        canUsePlayCoreImmediate: canUsePlayCoreImmediate,
        storeUrl: AppConstants.playStoreUrl,
        message:
            'Pembaruan wajib tersedia di Google Play Store. Silakan perbarui aplikasi untuk melanjutkan.',
      );
    }

    // 3. Anti-bypass offline: jika sebelumnya pernah terdeteksi versi lebih baru dan belum diperbarui
    final stillPendingVersion = prefs.getString(_keyPendingMandatoryVersion);
    if (stillPendingVersion != null &&
        isNewerVersion(stillPendingVersion, currentVersion)) {
      return AppUpdateInfo(
        currentVersion: currentVersion,
        latestVersion: stillPendingVersion,
        updateRequired: true,
        canUsePlayCoreImmediate: false,
        storeUrl: AppConstants.playStoreUrl,
        message:
            'Pembaruan wajib ke versi $stillPendingVersion belum terpasang. Hubungkan ke internet dan perbarui di Google Play Store.',
      );
    }

    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: storeVersion ?? currentVersion,
      updateRequired: false,
      storeUrl: AppConstants.playStoreUrl,
      message: 'Aplikasi Anda sudah menggunakan versi terbaru.',
    );
  }

  /// Jalankan Google Play Immediate Update secara native (Android)
  /// Mengembalikan true jika sukses, false jika user membatalkan atau gagal
  Future<bool> triggerImmediatePlayUpdate() async {
    if (!_enableUpdateCheck || kIsWeb || !Platform.isAndroid) return false;
    try {
      final result = await InAppUpdate.performImmediateUpdate();
      return result == AppUpdateResult.success;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Immediate update fallback ke Play Store URL: $e');
      }
      return false;
    }
  }

  /// Buka halaman resmi Kasiran POS di Google Play Store
  Future<bool> openPlayStore() async {
    final uri = Uri.parse(AppConstants.playStoreUrl);
    if (await canLaunchUrl(uri)) {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    // Fallback market:// jika aplikasi Play Store tersedia langsung
    final marketUri =
        Uri.parse('market://details?id=${AppConstants.playStorePackageId}');
    if (await canLaunchUrl(marketUri)) {
      return await launchUrl(marketUri, mode: LaunchMode.externalApplication);
    }
    return false;
  }

  /// Tutup aplikasi secara paksa jika pengguna menolak melakukan pembaruan wajib
  Future<void> closeApplication() async {
    try {
      await SystemNavigator.pop(animated: true);
    } catch (_) {}
    // Pastikan proses benar-benar berakhir di platform non-Android / bila Activity tidak menutup
    if (!kIsWeb && !Platform.isIOS) {
      Future.delayed(const Duration(milliseconds: 250), () {
        exit(0);
      });
    }
  }
}
