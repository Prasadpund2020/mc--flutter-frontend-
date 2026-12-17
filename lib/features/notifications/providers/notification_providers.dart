import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/session_notifier.dart';
import '../../../core/storage/local_prefs_service.dart';
import '../data/models/notification_models.dart';
import '../data/repositories/notification_repository.dart';

final notificationsListProvider = FutureProvider.autoDispose
    .family<NotificationsListResponse, String?>((ref, type) {
      watchChanges(ref, const []);
      return ref
          .watch(notificationRepositoryProvider)
          .listNotifications(type: type);
    });

class _NotifSeenVersionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final _notifSeenVersionProvider =
    NotifierProvider<_NotifSeenVersionNotifier, int>(
      _NotifSeenVersionNotifier.new,
    );

String notificationScopeKey(SessionState session) {
  final userId =
      session.user?.customerId ??
      session.user?.driverId ??
      session.user?.vendorId ??
      session.user?.id ??
      'anon';
  return '${session.role.name}_$userId';
}

final unreadNotificationCountProvider = Provider<int>((ref) {
  ref.watch(_notifSeenVersionProvider);
  final session = ref.watch(sessionProvider);
  if (!session.isAuthenticated) return 0;

  final items = ref.watch(notificationsListProvider(null)).value?.items;
  if (items == null || items.isEmpty) return 0;

  final seenId = ref
      .watch(localPrefsProvider)
      .getLastSeenNotificationId(notificationScopeKey(session));
  return items.where((item) => item.id > seenId).length;
});

Future<void> markNotificationsSeen(WidgetRef ref, int latestId) async {
  if (latestId <= 0) return;
  final session = ref.read(sessionProvider);
  final scopeKey = notificationScopeKey(session);
  final prefs = ref.read(localPrefsProvider);
  if (latestId > prefs.getLastSeenNotificationId(scopeKey)) {
    await prefs.setLastSeenNotificationId(scopeKey, latestId);
    ref.read(_notifSeenVersionProvider.notifier).bump();
  }
}

final messagingStatusProvider = FutureProvider.autoDispose<MessagingStatus>((
  ref,
) {
  watchChanges(ref, const []);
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
