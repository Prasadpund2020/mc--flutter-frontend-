import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/notification_models.dart';

/// Repository for `/reference/app-version`, `/reference/webinar`, & `/telemetry/*`.
class TelemetryRepository {
  TelemetryRepository(this._client);

  final ApiClient _client;

  Future<AppVersionCheckResult> checkAppVersion({
    String appType = 'vendor',
    required num version,
  }) async {
    final res = await _client.get<AppVersionCheckResult>(
      ApiEndpoints.appVersion,
      queryParameters: {
        'appType': appType,
        'version': version,
      },
      skipAuth: true,
      parser: (raw) =>
          AppVersionCheckResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<WebinarBannerResult> getWebinarBanner() async {
    final res = await _client.get<WebinarBannerResult>(
      ApiEndpoints.webinar,
      parser: (raw) =>
          WebinarBannerResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> trackAppDownload({
    required String deviceId,
    required String platform,
    String appFlavor = 'vendor',
    String appVersion = '',
  }) async {
    await _client.post<Map<String, dynamic>>(
      ApiEndpoints.telemetryAppDownload,
      skipAuth: true,
      data: {
        'deviceId': deviceId,
        'platform': platform,
        'appFlavor': appFlavor,
        'appVersion': appVersion,
      },
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<void> linkAppDownload({
    required String deviceId,
    String appFlavor = 'vendor',
  }) async {
    await _client.post<Map<String, dynamic>>(
      ApiEndpoints.telemetryLinkAppDownload,
      data: {
        'deviceId': deviceId,
        'appFlavor': appFlavor,
      },
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<void> trackLinkClick(String name) async {
    await _client.post<Map<String, dynamic>>(
      ApiEndpoints.telemetryLinkClick,
      data: {'name': name},
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }
}

final telemetryRepositoryProvider = Provider<TelemetryRepository>((ref) {
  return TelemetryRepository(ref.watch(apiClientProvider));
});
