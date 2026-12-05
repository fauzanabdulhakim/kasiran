import 'package:shared_preferences/shared_preferences.dart';

class TourGuideService {
  static const String _keyPrefix = 'tour_guide_shown:';

  TourGuideService._();

  static final TourGuideService instance = TourGuideService._();

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    final existing = _prefs;
    if (existing != null) return existing;
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    return prefs;
  }

  String _keyForPage(String pageId) => '$_keyPrefix$pageId';

  Future<bool> hasShown(String pageId) async {
    final prefs = await _getPrefs();
    return prefs.getBool(_keyForPage(pageId)) ?? false;
  }

  Future<void> markShown(String pageId) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_keyForPage(pageId), true);
  }

  Future<void> reset(String pageId) async {
    final prefs = await _getPrefs();
    await prefs.remove(_keyForPage(pageId));
  }

  Future<void> resetAll() async {
    final prefs = await _getPrefs();
    final keys = prefs.getKeys().where((k) => k.startsWith(_keyPrefix)).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
  }
}
