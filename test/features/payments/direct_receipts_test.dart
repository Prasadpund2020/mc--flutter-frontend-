import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monthly_cards/features/drivers/data/models/driver_models.dart';
import 'package:monthly_cards/features/drivers/presentation/direct_receipts.dart';
import 'package:monthly_cards/features/payments/presentation/payment_method_fields.dart';

void main() {
  testWidgets('drivers choose a recipient for UPI but not cash', (
    tester,
  ) async {
    final note = TextEditingController();
    addTearDown(note.dispose);
    String? recipient;
    var mode = 'cash';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, update) => PaymentMethodFields(
              mode: mode,
              noteController: note,
              onChanged: (next) => update(() => mode = next),
              recipient: recipient,
              onRecipient: (choice) => update(() => recipient = choice),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Vendor directly'), findsNothing);
    await tester.tap(find.text('UPI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vendor directly'));
    await tester.pumpAndSettle();
    expect(recipient, 'vendor');
    expect(find.textContaining('vendor must confirm'), findsOneWidget);
    await tester.tap(find.text('Me (driver)'));
    await tester.pumpAndSettle();
    expect(recipient, 'driver');
  });

  for (final vendor in [true, false]) {
    testWidgets('direct payment verification access for vendor=$vendor', (
      tester,
    ) async {
      final row = DirectReceipt.fromJson({
        'id': 3,
        'driverId': 8,
        'driverName': 'Sam',
        'customerName': 'Rahul',
        'amount': '300.00',
        'mode': 'upi',
        'referenceText': 'Ref123',
        'status': 'pending',
        'paymentDate': '2026-12-15',
        'paymentTime': '11:00:00',
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            directReceiptsProvider.overrideWith((ref) async => [row]),
          ],
          child: MaterialApp(
            home: Scaffold(body: DirectReceiptsButton(canReview: vendor)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Awaiting verification'));
      await tester.pumpAndSettle();
      expect(find.text('Ref123'), findsOneWidget);
      expect(
        find.text('Verify receipt'),
        vendor ? findsOneWidget : findsNothing,
      );
      if (vendor) {
        await tester.tap(find.text('Verify receipt'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Check your bank'), findsOneWidget);
      }
    });
  }
}
