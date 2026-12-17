import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/storage/local_prefs_service.dart';
import 'package:monthly_cards/features/auth/data/models/auth_models.dart';
import 'package:monthly_cards/features/auth/data/models/geo_models.dart';
import 'package:monthly_cards/features/auth/providers/auth_providers.dart';
import 'package:monthly_cards/features/products/data/models/product_models.dart';
import 'package:monthly_cards/features/products/presentation/products_screen.dart';
import 'package:monthly_cards/features/products/presentation/stock_history_screen.dart';
import 'package:monthly_cards/features/products/providers/product_providers.dart';
import 'package:monthly_cards/features/settings/data/models/vendor_profile_models.dart';
import 'package:monthly_cards/features/settings/presentation/edit_profile_screen.dart';
import 'package:monthly_cards/features/settings/presentation/subscription_plans_screen.dart';
import 'package:monthly_cards/features/settings/providers/settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> setupPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  testWidgets('ProductsScreen renders active products, mandatory stock, and summary bar', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          productsListProvider.overrideWith(
            (ref) async => const ProductsListResult(
              active: [
                VendorProduct(
                  id: 1,
                  name: 'Normal 20 Ltr Jar',
                  unit: 'Jar',
                  unitId: 1,
                  rate: 30,
                  mrp: 15,
                  currentStock: 85,
                  defaultProduct: true,
                  todayEmptyCans: 10,
                ),
              ],
              suspended: [],
              totalActiveProducts: 1,
              totalStock: 85,
            ),
          ),
        ],
        child: const MaterialApp(home: ProductsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNothing);

    expect(find.text('Normal 20 Ltr Jar'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('₹30'), findsOneWidget);
    expect(find.text('85'), findsNWidgets(2)); // stat chip + summary bar
  });

  testWidgets('StockHistoryScreen renders ledger entries and totals', (tester) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          productStockHistoryProvider(1).overrideWith(
            (ref) async => const ProductStockHistory(
              productId: 1,
              currentStock: 85,
              totalAddedStock: 100,
              entries: [
                StockHistoryEntry(
                  id: 11,
                  productId: 1,
                  stock: 50,
                  stockDate: '2026-12-03',
                ),
              ],
            ),
          ),
        ],
        child: const MaterialApp(
          home: StockHistoryScreen(productId: 1, productName: '20 Ltr Jar'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026-12-03'), findsOneWidget);
    expect(find.text('+50'), findsOneWidget);
    expect(find.text('85'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
  });

  testWidgets('EditProfileScreen hydrates vendor fields from profile', (tester) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          countriesProvider.overrideWith((ref) async => const []),
          vendorProfileProvider.overrideWith(
            (ref) async => const VendorProfile(
              vendorId: 7,
              name: 'Himalaya Water Co',
              email: 'himalaya@example.com',
              contact: '9876543210',
              timezone: 'Asia/Dubai',
              upid: 'himalaya@upi',
            ),
          ),
        ],
        child: const MaterialApp(home: EditProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Himalaya Water Co'), findsOneWidget);
    await tester.ensureVisible(find.text('Profile Details'));
    await tester.tap(find.text('Profile Details'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Asia/Dubai'), findsOneWidget);
    expect(find.text('himalaya@example.com'), findsOneWidget);
    expect(find.text('himalaya@upi'), findsOneWidget);
  });

  testWidgets('SubscriptionPlansScreen displays current usage and paid plans', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          vendorUsageDetailProvider.overrideWith(
            (ref) async => const VendorUsageSummary(
              subscriptionType: 'Free',
              daysRemaining: 18,
              totalCustomersUsed: 25,
              driversUsed: 1,
              routesUsed: 2,
            ),
          ),
          plansByCountryProvider('India').overrideWith(
            (ref) async => const [
              SubscriptionPlan(
                id: 2,
                name: 'Basic',
                customerLimit: 250,
                driverLimit: 3,
                productLimit: 10,
                eventCustomerLimit: 20,
                monthlyPrice: 399,
                annualPrice: 3588,
                currency: 'INR',
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: SubscriptionPlansScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Current Plan: Free'), findsOneWidget);
    expect(find.text('18 days left'), findsOneWidget);
    expect(find.text('Basic'), findsOneWidget);
    expect(find.text('₹399/month'), findsOneWidget);
  });
}
