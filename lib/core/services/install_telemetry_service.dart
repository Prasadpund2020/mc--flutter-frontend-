import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../app/router/session_notifier.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../storage/local_prefs_service.dart';

/// Records anonymous first-open install telemetry and binds installs to logged-in accounts.
class InstallTelemetryService {
  InstallTelemetryService(this._client, this._prefs);

  final ApiClient _client;
  final LocalPrefsService _prefs;

  String _resolvePlatform() {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    return 'android';
  }

  String _resolveDeviceModel() {
    if (kIsWeb) return 'Web Browser';
    if (Platform.isIOS) return 'iOS Device';
    if (Platform.isAndroid) return 'Android Device';
    return Platform.operatingSystem;
  }

  String _resolveOsVersion() {
    if (kIsWeb) return '';
    final raw = Platform.operatingSystemVersion.trim();
    return raw.length > 32 ? raw.substring(0, 32) : raw;
  }

  Future<void> trackFirstOpenIfNeeded({String appFlavor = 'vendor'}) async {
    try {
      if (_prefs.isInstallTracked()) return;
      final deviceId = await _prefs.getOrCreateInstallId();
      final pkg = await PackageInfo.fromPlatform();
      final appVersion =
          pkg.version.length > 32 ? pkg.version.substring(0, 32) : pkg.version;

      await _client.post<void>(
        ApiEndpoints.telemetryAppDownload,
        skipAuth: true,
        data: {
          'deviceId': deviceId,
          'platform': _resolvePlatform(),
          'appFlavor': appFlavor,
          'appVersion': appVersion,
          'osVersion': _resolveOsVersion(),
          'deviceModel': _resolveDeviceModel(),
          'installSource': 'organic',
        },
        parser: (_) {},
      );
      await _prefs.markInstallTracked();
    } catch (_) {
      // Never block app startup or auth flows if offline.
    }
  }

  Future<void> linkSessionIfNeeded(SessionState session) async {
    try {
      if (!session.isAuthenticated || session.user == null) return;
      final appFlavor = session.role.name;
      final signature = '${appFlavor}_${session.user!.id}';

      await trackFirstOpenIfNeeded(appFlavor: appFlavor);

      if (_prefs.getLinkedInstallSignature() == signature) return;
      final deviceId = await _prefs.getOrCreateInstallId();

      await _client.post<void>(
        ApiEndpoints.telemetryLinkAppDownload,
        data: {
          'deviceId': deviceId,
          'appFlavor': appFlavor,
        },
        parser: (_) {},
      );
      await _prefs.setLinkedInstallSignature(signature);
    } catch (_) {
      // Non-fatal; will retry on next startup or login.
    }
  }
}

final installTelemetryServiceProvider = Provider<InstallTelemetryService>(
  (ref) => InstallTelemetryService(
    ref.watch(apiClientProvider),
    ref.watch(localPrefsProvider),
  ),
);
