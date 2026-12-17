import 'package:monthly_cards/features/products/presentation/inventory_verification_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/app/app.dart';
import 'package:monthly_cards/app/config/app_constants.dart';
import 'package:monthly_cards/app/router/session_notifier.dart';
import 'package:monthly_cards/core/localization/app_localizations.dart';
import 'package:monthly_cards/core/services/connectivity_service.dart';
import 'package:monthly_cards/core/storage/local_prefs_service.dart';
import 'package:monthly_cards/features/auth/data/models/auth_models.dart';
import 'package:monthly_cards/features/auth/providers/auth_providers.dart';
import 'package:monthly_cards/features/cards/data/models/card_models.dart';
import 'package:monthly_cards/features/cards/providers/card_providers.dart';
import 'package:monthly_cards/features/customers/providers/customer_providers.dart';
import 'package:monthly_cards/features/reports/data/models/report_models.dart';
import 'package:monthly_cards/features/reports/providers/report_providers.dart';
import 'package:monthly_cards/features/settings/data/models/vendor_profile_models.dart';
import 'package:monthly_cards/features/settings/providers/settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('one-time inventory gate requires physical counts and confirmation', (tester) async {
    final english = await tester.runAsync(() => AppLocalizations.load('en'));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        l10nProvider.overrideWithValue(english!),
        sessionProvider.overrideWith(_AuthenticatedFakeSessionNotifier.new),
        inventoryVerificationProvider.overrideWith((ref) async => {
          'verified': false, 'tracking': false,
          'products': [
            {'id': 1, 'name': 'Jar', 'unit': '20L', 'recorded': 15},
            {'id': 2, 'name': 'Jar', 'unit': '10L', 'recorded': -2},
          ],
        }),
      ],
      child: const MaterialApp(home: InventoryVerificationScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Actual stock'), findsOneWidget);
    expect(find.text('Stock on file: -2'), findsWidgets);
    expect(find.byType(ModalBarrier), findsWidgets);
    final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields.first.controller!.text, '15');
    expect(fields.last.controller!.text, isEmpty);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await tester.enterText(find.byType(TextField).last, '-5');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm and continue'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter a valid quantity'), findsOneWidget);
  });

  testWidgets('App boots to Vendor Login screen with Monthly Cards branding', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MonthlyCardsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.appTagline), findsOneWidget);
    expect(find.text('Vendor Login'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets(
    'Authenticated shell handles tab switches, drawer, and session rebuilds cleanly',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            connectivityStreamProvider.overrideWith((ref) => Stream.value(true)),
            localeProvider.overrideWith(_FakeLocaleNotifier.new),
            inventoryVerificationProvider.overrideWith((ref) async => {'verified': true}),
            sessionProvider.overrideWith(_AuthenticatedFakeSessionNotifier.new),
            authControllerProvider.overrideWith(_NoopAuthController.new),
            customersListProvider.overrideWith((ref, _) async => const []),
            allActiveCustomersProvider.overrideWith((ref) async => const []),
            dailyCardsProvider.overrideWith(
              (ref, _) async => const DailyCardsResponse(
                items: [],
                summary: DailyCardsSummary(),
              ),
            ),
            cardReportProvider.overrideWith(
              (ref, _) async => const CardReportResponse(
                fromDate: '2026-12-01',
                toDate: '2026-12-04',
                customers: [],
              ),
            ),
            vendorProfileProvider.overrideWith(
              (ref) async => const VendorProfile(
                vendorId: 7,
                name: 'Aqua Pure',
                email: 'a@b.com',
                contact: '9876543210',
              ),
            ),
          ],
          child: const MonthlyCardsApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Switch across shell branches via bottom navigation
      await tester.tap(find.text('Entries'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Reports'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Settings'));
      await tester.pump(const Duration(milliseconds: 250));

      // Open drawer, switch branch from drawer, and trigger session/locale rebuilds
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Aqua Pure'), findsWidgets);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MonthlyCardsApp)),
      );
      container
          .read(sessionProvider.notifier)
          .updateUsage(const VendorUsageSummary(totalCustomersUsed: 12));
      await container.read(localeProvider.notifier).setLanguage('hi');
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byIcon(Icons.credit_card_outlined));
      await tester.pump(const Duration(milliseconds: 300));

      await container.read(localeProvider.notifier).setLanguage('en');
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Customers'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}

class _FakeLocaleNotifier extends LocaleNotifier {
  @override
  LocaleState build() => LocaleState(
        locale: const Locale('en'),
        l10n: AppLocalizations(
          languageCode: 'en',
          activeStrings: const {},
          fallbackStrings: const {},
        ),
      );

  @override
  Future<void> setLanguage(String code) async {
    state = LocaleState(
      locale: Locale(code),
      l10n: AppLocalizations(
        languageCode: code,
        activeStrings: const {},
        fallbackStrings: const {},
      ),
    );
  }
}

class _AuthenticatedFakeSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionState(
        status: AuthStatus.authenticated,
        role: AppUserRole.vendor,
        displayName: 'Aqua Pure',
        user: AuthUser(
          role: AppUserRole.vendor,
          name: 'Aqua Pure',
          id: '7',
          vendorId: 7,
        ),
      );

  @override
  Future<void> hydrate() async {}
}

class _NoopAuthController extends AuthController {
  @override
  Future<void> refreshVendorUsageSilently() async {}
}
