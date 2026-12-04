import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/config/app_constants.dart';

/// Non-sensitive local preferences (language selection, cached user summary).
class LocalPrefsService {
  LocalPrefsService(this._prefs);

  final SharedPreferences _prefs;

  static const String _userSnapshotKey = 'mc_user_snapshot';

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
}

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope',
  ),
);

final localPrefsProvider = Provider<LocalPrefsService>(
  (ref) => LocalPrefsService(ref.watch(sharedPreferencesProvider)),
);
