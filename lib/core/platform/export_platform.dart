import 'package:flutter/services.dart';

/// Hasil penyimpanan file ekspor ke folder publik Download/KasiranPOS
class PublicExportResult {
  final bool saved;
  final String? displayPath;
  final String? uri;

  const PublicExportResult({
    required this.saved,
    this.displayPath,
    this.uri,
  });
}

/// Bridge MethodChannel `kasiran/export` untuk menyimpan salinan ekspor ke Download/KasiranPOS
/// (via MediaStore.Downloads pada Android 10-16 tanpa izin penyimpanan) dan membuka folder Unduhan
class ExportPlatform {
  static const MethodChannel _channel = MethodChannel('kasiran/export');

  static Future<PublicExportResult> saveToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'saveToDownloads',
        <String, dynamic>{
          'sourcePath': sourcePath,
          'fileName': fileName,
          'mimeType': mimeType,
        },
      );
      if (raw == null) {
        return const PublicExportResult(saved: false);
      }
      return PublicExportResult(
        saved: raw['saved'] == true,
        displayPath: raw['displayPath'] as String?,
        uri: raw['uri'] as String?,
      );
    } on MissingPluginException {
      // Aman untuk lingkungan unit test tanpa plugin Android
      return const PublicExportResult(saved: false);
    } catch (_) {
      return const PublicExportResult(saved: false);
    }
  }

  static Future<bool> openDownloadsFolder() async {
    try {
      final ok = await _channel.invokeMethod<bool>('openDownloadsFolder');
      return ok == true;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
