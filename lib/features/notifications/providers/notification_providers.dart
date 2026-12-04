import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/notification_models.dart';
import '../data/repositories/notification_repository.dart';

final notificationsListProvider =
    FutureProvider.family<NotificationsListResponse, String?>((ref, type) {
  return ref.watch(notificationRepositoryProvider).listNotifications(
        type: type,
      );
});

final messagingStatusProvider = FutureProvider<MessagingStatus>((ref) {
  return ref.watch(notificationRepositoryProvider).getMessagingStatus();
});

class NotificationController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  NotificationRepository get _repo => ref.read(notificationRepositoryProvider);

  Future<NotificationItem?> sendNotification({
    required int customerId,
    required String title,
    required String text,
    String type = 'alert',
    bool showCustomer = true,
    bool showDriver = false,
    bool sendEmail = false,
    bool sendPush = false,
  }) async {
    state = const AsyncLoading();
    NotificationItem? created;
    state = await AsyncValue.guard(() async {
      created = await _repo.createNotification(
        customerId: customerId,
        title: title,
        text: text,
        type: type,
        showCustomer: showCustomer,
        showDriver: showDriver,
        sendEmail: sendEmail,
        sendPush: sendPush,
      );
      ref.invalidate(notificationsListProvider);
    });
    return state.hasError ? null : created;
  }

  Future<bool> deleteNotification(int id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repo.deleteNotification(id);
      ref.invalidate(notificationsListProvider);
    });
    return !state.hasError;
  }

  Future<int?> cleanupOld({int retentionDays = 10}) async {
    state = const AsyncLoading();
    int? deleted;
    state = await AsyncValue.guard(() async {
      deleted = await _repo.cleanupOld(retentionDays: retentionDays);
      ref.invalidate(notificationsListProvider);
    });
    return state.hasError ? null : deleted;
  }

  Future<bool> sendTestEmail({required String toEmail}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repo.sendTestEmail(toEmail: toEmail);
    });
    return !state.hasError;
  }
}

final notificationControllerProvider =
    NotifierProvider<NotificationController, AsyncValue<void>>(
  NotificationController.new,
);
