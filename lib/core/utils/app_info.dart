import 'package:package_info_plus/package_info_plus.dart';

class AppInfo {
  static PackageInfo? _cache;

  static Future<PackageInfo> _load() async {
    if (_cache != null) return _cache!;
    _cache = await PackageInfo.fromPlatform();
    return _cache!;
  }

  static Future<String> appName() async {
    final info = await _load();
    return info.appName;
  }

  static Future<String> version() async {
    final info = await _load();
    return info.version;
  }

  static Future<String> buildNumber() async {
    final info = await _load();
    return info.buildNumber;
  }

  static Future<String> packageName() async {
    final info = await _load();
    return info.packageName;
  }
}
