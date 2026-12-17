import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../app/config/app_constants.dart';

/// Encrypted key-value storage for JWT tokens and session flags.
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ?? const FlutterSecureStorage(aOptions: AndroidOptions());

  final FlutterSecureStorage _storage;

  Future<String?> pendingSave(String key) => _storage.read(key: key);
  Future<void> storePendingSave(String key, String? value) => _enqueue(() =>
      value == null ? _storage.delete(key: key) : _storage.write(key: key, value: value));

  Future<String?> getAccessToken() =>
      _storage.read(key: AppConstants.accessTokenKey);

  Future<String?> getRefreshToken() =>
      _storage.read(key: AppConstants.refreshTokenKey);

  // Serialize refresh, logout and login writes so an earlier write cannot
  // finish after a later session has stored its credentials.
  Future<void> _pending = Future.value();

  Future<void> _enqueue(Future<void> Function() write) {
    final next = _pending.then((_) => write());
    _pending = next.catchError((Object _) {});
    return next;
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) => _enqueue(() async {
    await Future.wait([
      _storage.write(key: AppConstants.accessTokenKey, value: accessToken),
      _storage.write(key: AppConstants.refreshTokenKey, value: refreshToken),
    ]);
  });

  Future<void> clearTokens() => _enqueue(() async {
    await Future.wait([
      _storage.delete(key: AppConstants.accessTokenKey),
      _storage.delete(key: AppConstants.refreshTokenKey),
    ]);
  });

  Future<bool> getRememberMe() async {
    final val = await _storage.read(key: AppConstants.rememberMeKey);
    return val == 'true';
  }

  Future<void> setRememberMe(bool remember) => _storage.write(
    key: AppConstants.rememberMeKey,
    value: remember ? 'true' : 'false',
  );
}

final secureStorageProvider = Provider<SecureStorageService>(
  (ref) => SecureStorageService(),
);
