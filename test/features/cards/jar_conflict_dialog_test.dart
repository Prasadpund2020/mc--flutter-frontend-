import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/localization/app_localizations.dart';
import 'package:monthly_cards/core/network/api_exception.dart';
import 'package:monthly_cards/features/cards/presentation/jar_conflict_dialog.dart';

void main() {
  for (final language in kSupportedLanguages) {
    testWidgets('jar conflict explains both counts in ${language.code}', (
      tester,
    ) async {
      final strings = await tester.runAsync(
        () => AppLocalizations.load(language.code),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [l10nProvider.overrideWithValue(strings!)],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                return TextButton(
                  onPressed: () => showJarConflict(
                    context,
                    ref,
                    const ApiException(
                      type: ApiErrorType.validation,
                      message: 'fallback',
                      details: {
                        'code': 'JAR_RETURN_CONFLICT',
                        'date': '2026-12-03',
                        'available': 17,
                        'returned': 38,
                      },
                    ),
                  ),
                  child: const Text('Save'),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text(strings.tr('jar_conflict_title')), findsOneWidget);
      for (final value in ['03/12/2026', '17', '38']) {
        expect(find.textContaining(value), findsOneWidget);
      }
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  }
}
