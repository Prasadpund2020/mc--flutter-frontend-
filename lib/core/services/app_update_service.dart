import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../features/notifications/data/models/notification_models.dart';
import '../../features/notifications/data/repositories/notification_repository.dart';
import '../../features/notifications/data/repositories/telemetry_repository.dart';
import '../../app/config/app_constants.dart';
import 'launcher_service.dart';

/// Handles version check against `/reference/app-version`, telemetry clicks, & push token sync.
class AppUpdateService {
  const AppUpdateService();

  Future<AppVersionCheckResult?> checkForUpdate({
    required TelemetryRepository telemetryRepo,
    String appType = 'vendor',
  }) async {
    try {
      final info = await PackageInfo.fromPlatform();
      final buildNum = num.tryParse(info.buildNumber) ?? 1;
      return await telemetryRepo.checkAppVersion(
        appType: appType,
        version: buildNum,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> promptUpdateIfAvailable({
    required BuildContext context,
    required WidgetRef ref,
    String appType = 'vendor',
  }) async {
    final result = await checkForUpdate(
      telemetryRepo: ref.read(telemetryRepositoryProvider),
      appType: appType,
    );
    if (result == null || result.upToDate || !context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Available'),
        content: Text(
          'A newer version (${result.latestVersion}) of Monthly Cards is available. Update now for the latest fixes and features.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(launcherServiceProvider)
                  .openExternalUrl(AppConstants.playStoreUrl);
            },
            child: const Text('Update Now'),
          ),
        ],
      ),
    );
  }

  /// Syncs a push token to `/notifications/device-token` without crashing if unavailable.
  Future<void> syncPushTokenSilently({
    required NotificationRepository notificationRepo,
    required String? token,
  }) async {
    if (token == null || token.trim().length < 10) return;
    try {
      await notificationRepo.registerDeviceToken(token.trim());
    } catch (e) {
      debugPrint('Push token sync skipped: $e');
    }
  }

  /// Logs feature usage telemetry silently (`/telemetry/link-click`).
  Future<void> logFeatureClickSilently({
    required TelemetryRepository telemetryRepo,
    required String featureName,
  }) async {
    try {
      await telemetryRepo.trackLinkClick(featureName);
    } catch (_) {
      // Telemetry failures never interrupt user flow.
    }
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>(
  (ref) => const AppUpdateService(),
);
