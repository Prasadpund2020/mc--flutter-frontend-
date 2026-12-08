import 'dart:convert';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/config/app_constants.dart';

/// Non-sensitive local preferences (language selection, cached user summary).
class LocalPrefsService {
  LocalPrefsService(this._prefs);

  final SharedPreferences _prefs;

  static const String _userSnapshotKey = 'mc_user_snapshot';
  static const String _cachedCountriesKey = 'mc_cached_countries';

  String getLanguageCode() =>
      _prefs.getString(AppConstants.languageCodeKey) ?? 'en';

  Future<bool> setLanguageCode(String code) =>
      _prefs.setString(AppConstants.languageCodeKey, code);

  Map<String, dynamic>? getUserSnapshot() {
    final raw = _prefs.getString(_userSnapshotKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveUserSnapshot(Map<String, dynamic> user) =>
      _prefs.setString(_userSnapshotKey, jsonEncode(user));

  Future<bool> clearUserSnapshot() => _prefs.remove(_userSnapshotKey);

  /// Returns a per-install UUID persisted locally (reset when app is uninstalled).
  Future<String> getOrCreateInstallId() async {
    final existing = _prefs.getString(AppConstants.installDeviceIdKey);
    if (existing != null && existing.length >= 8) {
      return existing;
    }
    final generated = _generateUuidV4();
    await _prefs.setString(AppConstants.installDeviceIdKey, generated);
    return generated;
  }

  bool isInstallTracked() =>
      _prefs.getBool(AppConstants.installTrackedKey) ?? false;

  Future<bool> markInstallTracked() =>
      _prefs.setBool(AppConstants.installTrackedKey, true);

  String? getLinkedInstallSignature() =>
      _prefs.getString(AppConstants.installLinkedSignatureKey);

  Future<bool> setLinkedInstallSignature(String signature) =>
      _prefs.setString(AppConstants.installLinkedSignatureKey, signature);

  int getLastSeenNotificationId(String scopeKey) =>
      _prefs.getInt('mc_notif_seen_$scopeKey') ?? 0;

  Future<bool> setLastSeenNotificationId(String scopeKey, int id) =>
      _prefs.setInt('mc_notif_seen_$scopeKey', id);

  List<Map<String, dynamic>>? getCachedCountries() {
    final raw = _prefs.getString(_cachedCountriesKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveCachedCountries(List<Map<String, dynamic>> countries) =>
      _prefs.setString(_cachedCountriesKey, jsonEncode(countries));

  static String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope',
  ),
);

final localPrefsProvider = Provider<LocalPrefsService>(
  (ref) => LocalPrefsService(ref.watch(sharedPreferencesProvider)),
);
