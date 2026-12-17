import 'package:monthly_cards/core/localization/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monthly_cards/features/cards/data/repositories/card_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/features/cards/presentation/deleted_entries.dart';

class _Archive implements CardRepository {
  @override
  Future<Map<String, dynamic>> deletedHistory(
    int customerId,
    String type,
    int? before,
  ) async => {
    'items': [
      {
        'id': 45,
        'deletedBy': 5,
        'deletedAt': '2026-12-17 10:00:00',
        'reason': 'Removed with delivery',
        'cardId': 87,
        'original': {
          'amount': 100,
          'paymentMode': 'cash',
          'paymentText': 'Test receipt',
          'date': '2026-12-16',
        },
      },
    ],
  };
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('vendor archive shows payment details without restore', (
    tester,
  ) async {
    final strings = await tester.runAsync(() => AppLocalizations.load('en'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          l10nProvider.overrideWithValue(strings!),
          cardRepositoryProvider.overrideWithValue(_Archive()),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DeletedButton(customerId: 7, payments: true)),
        ),
      ),
    );
    await tester.tap(find.text('Deleted'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('CASH'));
    await tester.pumpAndSettle();
    expect(find.text('Delivery'), findsOneWidget);
    expect(find.text('#87'), findsOneWidget);
    expect(find.text('Test receipt'), findsOneWidget);
    expect(find.text('Restore'), findsNothing);
  });

  for (final eligible in [true, false]) {
    testWidgets(
      'payment removal eligibility $eligible and default preservation',
      (tester) async {
        final strings = await tester.runAsync(
          () => AppLocalizations.load('en'),
        );
        bool? result;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [l10nProvider.overrideWithValue(strings!)],
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () async {
                      result = await showDialog<bool>(
                        context: context,
                        builder: (_) => DeleteEntryDialog(
                          preview: {
                            'customer': 'Rahul',
                            'date': '2026-12-16',
                            'product': 'Jar',
                            'quantity': 5,
                            'amount': 250,
                            'stock': 95,
                            'stockAfter': 100,
                            'jars': 5,
                            'jarsAfter': 0,
                            'orderId': 125,
                            'paymentId': 12,
                            'paymentAmount': 100,
                            'canRemovePayment': eligible,
                            'balance': 150,
                            'balanceAfter': -100,
                            'balanceWithoutPayment': 0,
                          },
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(find.textContaining('advance'), findsOneWidget);
        expect(find.textContaining('Delivery reversed'), findsOneWidget);
        expect(find.byType(Checkbox), eligible ? findsOneWidget : findsNothing);
        if (eligible) {
          expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, false);
          await tester.tap(find.byType(Checkbox));
          await tester.pumpAndSettle();
          expect(find.textContaining('Settled'), findsOneWidget);
        }
        await tester.tap(find.text('Delete Entry'));
        await tester.pumpAndSettle();
        expect(result, eligible);
      },
    );
  }
}
