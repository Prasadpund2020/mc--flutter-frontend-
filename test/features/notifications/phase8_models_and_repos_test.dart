import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/network/api_client.dart';
import 'package:monthly_cards/core/network/api_endpoints.dart';
import 'package:monthly_cards/features/notifications/data/models/notification_models.dart';
import 'package:monthly_cards/features/notifications/data/repositories/notification_repository.dart';
import 'package:monthly_cards/features/notifications/data/repositories/telemetry_repository.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _ok(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode({'success': true, 'data': data}),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('Phase 8 Models', () {
    test('NotificationsListResponse, MessagingStatus, and AppVersionCheckResult parse cleanly', () {
      final list = NotificationsListResponse.fromJson({
        'items': [
          {
            'id': 15,
            'title': 'Payment Reminder',
            'text': 'Your bill of 400 is due',
            'type': 'wallet',
            'date': '2026-12-04',
            'datetime': '2026-12-04 10:00:00',
            'link': 'payment.html',
            'customerId': 12,
            'customerName': 'Ali Mohammed',
            'visibility': {'customer': true, 'vendor': false, 'driver': false},
          },
        ],
        'pagination': {'total': 1},
      });
      expect(list.items.single.type, 'wallet');
      expect(list.items.single.visibility.customer, isTrue);

      final status = MessagingStatus.fromJson({
        'email': {'provider': 'smtp', 'smtpConfigured': true},
        'whatsapp': {'enabled': false, 'status': 'deferred_pending_templates'},
        'push': {'enabled': true},
        'cronJobs': {'matchingVendorInWindow': true},
      });
      expect(status.smtpConfigured, isTrue);
      expect(status.pushEnabled, isTrue);

      final version = AppVersionCheckResult.fromJson({
        'appType': 'vendor',
        'currentVersion': 55,
        'latestVersion': 56,
        'upToDate': false,
        'status': 'update_required',
      });
      expect(version.upToDate, isFalse);
      expect(version.latestVersion, 56);
    });
  });

  group('Phase 8 Repositories', () {
    test('NotificationRepository & TelemetryRepository hit expected endpoints', () async {
      final calls = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        calls.add('${options.method} ${options.path}');
        if (options.path == ApiEndpoints.notifications && options.method == 'GET') {
          return _ok({'items': const [], 'pagination': {'total': 0}});
        }
        if (options.path == ApiEndpoints.notificationsCleanup) {
          return _ok({'deletedCount': 5});
        }
        if (options.path == ApiEndpoints.notificationMessagingStatus) {
          return _ok({'email': {'provider': 'smtp', 'smtpConfigured': true}});
        }
        if (options.path == ApiEndpoints.appVersion) {
          return _ok({
            'appType': 'vendor',
            'currentVersion': 55,
            'latestVersion': 55,
            'upToDate': true,
            'status': 'updated',
          });
        }
        return _ok({'updated': true});
      });

      final client = ApiClient(rawDio: dio);
      final notifRepo = NotificationRepository(client);
      final telemetryRepo = TelemetryRepository(client);

      await notifRepo.listNotifications();
      final deleted = await notifRepo.cleanupOld(retentionDays: 10);
      expect(deleted, 5);

      await notifRepo.registerDeviceToken('fcm_sample_token_1234567890');
      await notifRepo.getMessagingStatus();

      final ver = await telemetryRepo.checkAppVersion(version: 55);
      expect(ver.upToDate, isTrue);
      await telemetryRepo.trackLinkClick('dashboard');

      expect(calls, [
        'GET ${ApiEndpoints.notifications}',
        'POST ${ApiEndpoints.notificationsCleanup}',
        'PUT ${ApiEndpoints.notificationDeviceToken}',
        'GET ${ApiEndpoints.notificationMessagingStatus}',
        'GET ${ApiEndpoints.appVersion}',
        'POST ${ApiEndpoints.telemetryLinkClick}',
      ]);
    });
  });
}
