import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/notification_models.dart';

/// Repository for `/api/v1/notifications/*` endpoints.
class NotificationRepository {
  NotificationRepository(this._client);

  final ApiClient _client;

  Future<NotificationsListResponse> listNotifications({
    int? customerId,
    String? type,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await _client.get<NotificationsListResponse>(
      ApiEndpoints.notifications,
      queryParameters: {
        'customerId': ?customerId,
        'type': ?type,
        'page': page,
        'limit': limit,
      },
      parser: (raw) =>
          NotificationsListResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<NotificationItem> createNotification({
    required int customerId,
    required String title,
    required String text,
    String type = 'alert',
    String link = '',
    bool showCustomer = true,
    bool showVendor = false,
    bool showDriver = false,
    bool sendEmail = false,
    bool sendPush = false,
  }) async {
    final res = await _client.post<NotificationItem>(
      ApiEndpoints.notifications,
      data: {
        'customerId': customerId,
        'title': title.trim(),
        'text': text.trim(),
        'type': type,
        'link': link,
        'showCustomer': showCustomer,
        'showVendor': showVendor,
        'showDriver': showDriver,
        'sendEmail': sendEmail,
        'sendPush': sendPush,
      },
      parser: (raw) {
        final map = raw as Map<String, dynamic>;
        final inner = map['notification'] as Map<String, dynamic>? ?? map;
        return NotificationItem.fromJson(inner);
      },
    );
    return res.data;
  }

  Future<void> deleteNotification(int id) async {
    await _client.delete<Map<String, dynamic>>(
      ApiEndpoints.notificationById(id),
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<int> cleanupOld({int retentionDays = 10}) async {
    final res = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.notificationsCleanup,
      data: {'retentionDays': retentionDays},
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
    return (res.data['deletedCount'] as num?)?.toInt() ?? 0;
  }

  Future<void> registerDeviceToken(String token) async {
    await _client.put<Map<String, dynamic>>(
      ApiEndpoints.notificationDeviceToken,
      data: {'token': token.trim()},
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<void> clearDeviceToken() async {
    await _client.delete<Map<String, dynamic>>(
      ApiEndpoints.notificationDeviceToken,
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<MessagingStatus> getMessagingStatus() async {
    final res = await _client.get<MessagingStatus>(
      ApiEndpoints.notificationMessagingStatus,
      parser: (raw) => MessagingStatus.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> sendTestEmail({
    required String toEmail,
    String toName = '',
    String subject = 'Monthly Cards Test Email',
    String message = 'Your Monthly Cards email configuration is working.',
  }) async {
    await _client.post<Map<String, dynamic>>(
      ApiEndpoints.notificationTestEmail,
      data: {
        'toEmail': toEmail.trim(),
        'toName': toName.trim(),
        'subject': subject.trim(),
        'message': message.trim(),
      },
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(apiClientProvider));
});
