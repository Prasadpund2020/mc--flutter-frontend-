import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/app/router/session_notifier.dart';
import 'package:monthly_cards/core/localization/app_localizations.dart';
import 'package:monthly_cards/core/storage/local_prefs_service.dart';
import 'package:monthly_cards/features/auth/presentation/change_password_screen.dart';
import 'package:monthly_cards/features/auth/presentation/forgot_password_screen.dart';
import 'package:monthly_cards/features/auth/presentation/login_screen.dart';
import 'package:monthly_cards/shared/widgets/dialogs/language_picker_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> setupPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  testWidgets('LoginScreen switches between Vendor, Driver, and Customer modes', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vendor Login'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.tap(find.text('Driver'));
    await tester.pumpAndSettle();
    expect(find.text('Driver Login'), findsOneWidget);
    expect(find.text('Create Account'), findsNothing);

    await tester.tap(find.text('Customer'));
    await tester.pumpAndSettle();
    expect(find.text('Customer Login'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('ForgotPasswordScreen renders request OTP card and validates input', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(
          home: ForgotPasswordScreen(initialRole: AppUserRole.vendor),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);

    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Mobile number or email is required'), findsOneWidget);
  });

  testWidgets('ChangePasswordScreen validates password mismatch', (tester) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: ChangePasswordScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'oldpass');
    await tester.enterText(fields.at(1), 'newpass1');
    await tester.enterText(fields.at(2), 'mismatch');

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('LanguagePickerSheet lists all 7 supported languages', (tester) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: Scaffold(body: LanguagePickerSheet())),
      ),
    );
    await tester.pumpAndSettle();

    for (final lang in kSupportedLanguages) {
      expect(find.text(lang.nativeName), findsOneWidget);
    }
  });
}
