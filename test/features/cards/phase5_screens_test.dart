import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/storage/local_prefs_service.dart';
import 'package:monthly_cards/features/cards/data/models/card_models.dart';
import 'package:monthly_cards/features/cards/presentation/customer_monthly_card_screen.dart';
import 'package:monthly_cards/features/cards/presentation/daily_entries_screen.dart';
import 'package:monthly_cards/features/cards/providers/card_providers.dart';
import 'package:monthly_cards/features/customers/data/models/customer_models.dart';
import 'package:monthly_cards/features/customers/providers/customer_providers.dart';
import 'package:monthly_cards/features/orders/data/models/order_models.dart';
import 'package:monthly_cards/features/orders/presentation/orders_screen.dart';
import 'package:monthly_cards/features/orders/providers/order_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> setupPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  testWidgets('DailyEntriesScreen renders customer form, WhatsApp share, and summary bar', (
    tester,
  ) async {
    final prefs = await setupPrefs();
    const customer = CustomerItem(
      customerId: 1,
      vendorId: 7,
      name: 'Customer 1',
      contact: '9876543210',
      balanceCan: 6,
    );
    const product = CustomerProductAssignment(
      assignmentId: 10,
      productId: 4,
      productName: 'Normal 20 Ltr Jar',
      rate: 35,
      defaultProduct: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          allActiveCustomersProvider.overrideWith((ref) async => const [customer]),
          customerProductsProvider(1).overrideWith((ref) async => const [product]),
          cardPreviewProvider.overrideWith(
            (ref, q) async => const CardEntryPreview(
              customerId: 1,
              customerName: 'Customer 1',
              productId: 4,
              productName: 'Normal 20 Ltr Jar',
              rate: 35,
              returnable: true,
              previousBottleBalance: 6,
            ),
          ),
          dailyCardsProvider.overrideWith(
            (ref, q) async => const DailyCardsResponse(
              items: [
                CardEntryItem(
                  cardId: 50,
                  customerId: 1,
                  customerName: 'Customer 1',
                  productId: 4,
                  productName: 'Normal 20 Ltr Jar',
                  date: '2026-12-04',
                  purchaseCan: 2,
                  emptyCan: 1,
                  balanceCan: 7,
                  rate: 35,
                  amount: 70,
                ),
              ],
              summary: DailyCardsSummary(
                totalPurchaseCan: 2,
                totalEmptyCan: 1,
                totalAmount: 70,
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DailyEntriesScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Customer 1'), findsWidgets);
    expect(find.text('Share on WhatsApp'), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
  });

  testWidgets('CustomerMonthlyCardScreen renders Daily, Monthly, and Yearly tabs', (
    tester,
  ) async {
    final prefs = await setupPrefs();
    final now = DateTime.now();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          customerProductsProvider(12).overrideWith(
            (ref) async => const [
              CustomerProductAssignment(
                assignmentId: 10,
                productId: 4,
                productName: '20 Ltr Jar',
                rate: 35,
                defaultProduct: true,
              ),
            ],
          ),
          customerMonthlyCardProvider(
            MonthlyCardQuery(
              customerId: 12,
              productId: 4,
              year: now.year,
              month: now.month,
            ),
          ).overrideWith(
            (ref) async => MonthlyCardResponse(
              customerId: 12,
              customerName: 'Ali Mohammed',
              product: const MonthlyCardProductInfo(id: 4, name: '20 Ltr Jar'),
              year: now.year,
              month: now.month,
              items: const [
                CardEntryItem(
                  cardId: 90,
                  customerId: 12,
                  productId: 4,
                  productName: '20 Ltr Jar',
                  date: '2026-12-01',
                  purchaseCan: 3,
                  emptyCan: 2,
                  balanceCan: 7,
                  rate: 35,
                  amount: 105,
                  deliveredBy: 'Ravi',
                ),
              ],
              totals: const MonthlyCardTotals(
                sold: 3,
                empty: 2,
                amount: 105,
                latestBalance: 7,
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: CustomerMonthlyCardScreen(customerId: 12),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);
    expect(find.text('Sold: 3 • Empty: 2 • Bal: 7'), findsOneWidget);
  });

  testWidgets('OrdersScreen renders upcoming orders with Complete & Postpone chips', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ordersListProvider(const OrderFilter(mode: 'upcoming')).overrideWith(
            (ref) async => const OrdersListResponse(
              items: [
                OrderItem(
                  id: 55,
                  customerId: 12,
                  customerName: 'Ali Mohammed',
                  productId: 4,
                  productName: '20 Ltr Jar',
                  date: '2026-12-05',
                  qty: 4,
                  status: 'pending',
                  placedBy: 'customer',
                  placedByName: 'Ali Mohammed',
                  orderType: 'Event',
                  permissions: OrderPermissions(
                    canEdit: true,
                    canCancel: true,
                    canPostpone: true,
                    canComplete: true,
                  ),
                ),
              ],
              total: 1,
            ),
          ),
        ],
        child: const MaterialApp(home: OrdersScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ali Mohammed'), findsOneWidget);
    expect(find.text('Complete'), findsOneWidget);
    expect(find.text('Postpone'), findsOneWidget);
  });

  testWidgets('DailyEntriesScreen handles reloaded non-identical product items and customer switch', (
    tester,
  ) async {
    final prefs = await setupPrefs();
    const customer1 = CustomerItem(
      customerId: 1,
      vendorId: 7,
      name: 'Customer 1',
      contact: '9876543210',
      balanceCan: 6,
    );
    const customer2 = CustomerItem(
      customerId: 2,
      vendorId: 7,
      name: 'Customer 2',
      contact: '9876543211',
      balanceCan: 3,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          allActiveCustomersProvider.overrideWith(
            (ref) async => const [customer1, customer2],
          ),
          customerProductsProvider(1).overrideWith(
            (ref) async => [
              CustomerProductAssignment(
                assignmentId: 10,
                productId: 4,
                productName: 'Normal 20 Ltr Jar',
                rate: 35,
                defaultProduct: true,
              ),
              CustomerProductAssignment(
                assignmentId: 10,
                productId: 4,
                productName: 'Normal 20 Ltr Jar',
                rate: 35,
              ),
            ],
          ),
          customerProductsProvider(2).overrideWith(
            (ref) async => [
              CustomerProductAssignment(
                assignmentId: 20,
                productId: 5,
                productName: 'Chilled Camper',
                rate: 45,
                defaultProduct: true,
              ),
            ],
          ),
          cardPreviewProvider.overrideWith(
            (ref, q) async => CardEntryPreview(
              customerId: q.customerId,
              customerName: 'Customer ${q.customerId}',
              productId: q.productId,
              productName: q.productId == 5 ? 'Chilled Camper' : 'Normal 20 Ltr Jar',
              rate: q.productId == 5 ? 45 : 35,
              returnable: true,
              previousBottleBalance: 4,
            ),
          ),
          dailyCardsProvider.overrideWith(
            (ref, q) async => const DailyCardsResponse(
              items: [],
              summary: DailyCardsSummary(),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DailyEntriesScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Normal 20 Ltr Jar (₹35)'), findsOneWidget);

    await tester.tap(find.text('Customer 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customer 2').last);
    await tester.pumpAndSettle();

    expect(find.text('Chilled Camper (₹45)'), findsOneWidget);
  });
}
