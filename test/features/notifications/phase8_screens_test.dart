import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/storage/local_prefs_service.dart';
import 'package:monthly_cards/features/notifications/data/models/notification_models.dart';
import 'package:monthly_cards/features/notifications/presentation/notifications_screen.dart';
import 'package:monthly_cards/features/notifications/providers/notification_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> setupPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  testWidgets('NotificationsScreen displays filter chips and notification cards', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          notificationsListProvider(null).overrideWith(
            (ref) async => const NotificationsListResponse(
              items: [
                NotificationItem(
                  id: 1,
                  title: 'Payment Received',
                  text: 'Ali Mohammed paid ₹400 via UPI',
                  type: 'wallet',
                  date: '2026-12-04',
                  datetime: '2026-12-04 09:45:00',
                  customerName: 'Ali Mohammed',
                ),
                NotificationItem(
                  id: 2,
                  title: 'Order Placed',
                  text: 'Ramesh ordered 5 jars for tomorrow',
                  type: 'check-list',
                  date: '2026-12-04',
                  customerName: 'Ramesh',
                ),
              ],
              total: 2,
            ),
          ),
        ],
        child: const MaterialApp(home: NotificationsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('Deliveries'), findsOneWidget);
    expect(find.text('Payment Received'), findsOneWidget);
    expect(find.text('Ali Mohammed paid ₹400 via UPI'), findsOneWidget);
    expect(find.text('Order Placed'), findsOneWidget);
  });
}
