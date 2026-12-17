import 'package:monthly_cards/features/payments/presentation/payment_export_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/storage/local_prefs_service.dart';
import 'package:monthly_cards/features/assets_tracking/data/models/asset_models.dart';
import 'package:monthly_cards/features/assets_tracking/presentation/assets_tracking_screen.dart';
import 'package:monthly_cards/features/assets_tracking/providers/asset_providers.dart';
import 'package:monthly_cards/features/expenses/data/models/expense_models.dart';
import 'package:monthly_cards/features/expenses/presentation/expenses_screen.dart';
import 'package:monthly_cards/features/expenses/providers/expense_providers.dart';
import 'package:monthly_cards/features/payments/data/models/payment_models.dart';
import 'package:monthly_cards/features/payments/presentation/customer_payment_history_screen.dart';
import 'package:monthly_cards/features/payments/presentation/payments_screen.dart';
import 'package:monthly_cards/features/payments/providers/payment_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('payment export offers dates only for collections', (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(home: Scaffold(body: PaymentExportSheet())),
    ));
    for (final label in ['Daily', 'Monthly', 'Yearly', 'Custom', 'PDF', 'CSV']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Outstanding'));
    await tester.pumpAndSettle();
    expect(find.text('Yearly'), findsNothing);
    expect(find.text('PDF'), findsNothing);
    expect(find.textContaining('CSV only'), findsOneWidget);
    expect(find.text('Share file'), findsOneWidget);
  });

  Future<SharedPreferences> setupPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  testWidgets('PaymentsScreen displays customer ledger, UPI button, and due totals', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          paymentSummaryProvider(const PaymentSummaryFilter()).overrideWith(
            (ref) async => const PaymentSummaryResponse(
              upiId: 'shop@upi',
              items: [
                CustomerLedgerRow(
                  customerId: 12,
                  name: 'Ali Mohammed',
                  totalPurchase: 1200,
                  totalPaid: 800,
                  netBalance: 400,
                  balanceStatus: 'due',
                  pendingAmount: 400,
                ),
              ],
              totals: PaymentSummaryTotals(
                totalPurchase: 1200,
                totalPaid: 800,
                totalDueAmount: 400,
                totalAdvanceAmount: 0,
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: PaymentsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ali Mohammed'), findsOneWidget);
    expect(find.text('Add Pay'), findsOneWidget);
    expect(find.text('UPI Request'), findsOneWidget);
    expect(find.text('UPI ID: shop@upi'), findsOneWidget);
  });

  testWidgets('Suspended customers allow settlement only while money is due', (tester) async {
    final prefs = await setupPrefs();
    for (final (status, due, allowed) in [
      ('suspended', 400, true),
      ('suspended', 0, false),
      ('archived', 400, false),
    ]) {
      final row = CustomerLedgerRow.fromJson({
        'customerId': 12, 'name': 'Ali', 'customerStatus': status, 'pendingAmount': due,
      });
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          paymentSummaryProvider(const PaymentSummaryFilter()).overrideWith(
            (ref) async => PaymentSummaryResponse(
              items: [row], totals: const PaymentSummaryTotals(),
            ),
          ),
        ],
        child: const MaterialApp(home: PaymentsScreen()),
      ));
      await tester.pumpAndSettle();
      expect(find.text(status == 'archived' ? 'Ali (Removed)' : 'Ali (Suspended)'), findsOneWidget);
      expect(find.text('Add Pay'), allowed ? findsOneWidget : findsNothing);
      expect(find.text('Remind'), findsNothing);
      expect(find.text('UPI Request'), findsNothing);
    }
  });

  testWidgets('CustomerPaymentHistoryScreen displays monthly ledger and items', (
    tester,
  ) async {
    final prefs = await setupPrefs();
    final now = DateTime.now();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          customerPaymentHistoryProvider(
            CustomerPaymentQuery(
              customerId: 12,
              year: now.year,
              month: now.month,
            ),
          ).overrideWith(
            (ref) async => CustomerPaymentHistoryResponse(
              customerId: 12,
              customerName: 'Ali Mohammed',
              monthlyLedger: MonthlyPaymentLedger(
                year: now.year,
                month: now.month,
                openingBalance: 100,
                monthPurchase: 700,
                monthPaid: 400,
                closingBalance: 400,
              ),
              overallSummary: const CustomerLedgerRow(
                customerId: 12,
                name: 'Ali Mohammed',
                totalPaid: 800,
                pendingAmount: 400,
                balanceStatus: 'due',
              ),
              items: const [
                PaymentEntryItem(
                  paymentId: 77,
                  customerId: 12,
                  amount: 400,
                  date: '2026-12-03',
                  paymentMode: 'upi',
                  paymentText: 'GPay',
                ),
              ],
            ),
          ),
        ],
        child: const MaterialApp(
          home: CustomerPaymentHistoryScreen(customerId: 12),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Monthly Ledger Summary'), findsOneWidget);
    expect(find.text('2026-12-03 • UPI • GPay'), findsOneWidget);
  });

  testWidgets('AssetsTrackingScreen renders Deposits & Dispensers tabs and summary', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          depositsListProvider('').overrideWith(
            (ref) async => const CustomerAssetsResponse(
              items: [
                CustomerAssetItem(
                  id: 5,
                  customerId: 12,
                  customerName: 'Ramesh Kumar',
                  productId: 4,
                  productName: '20 Ltr Jar',
                  deposit: 500,
                ),
              ],
              totalRecords: 1,
              totalDeposit: 500,
            ),
          ),
        ],
        child: const MaterialApp(home: AssetsTrackingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ramesh Kumar'), findsOneWidget);
    expect(find.text('Total Deposit'), findsOneWidget);
  });

  testWidgets('ExpensesScreen renders expense list, filter suggestions, and summary bar', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          expensesListProvider(const ExpenseFilter()).overrideWith(
            (ref) async => const ExpensesListResponse(
              items: [
                ExpenseItem(
                  id: 3,
                  type: 'Fuel',
                  employeeName: 'Suresh',
                  amount: 350,
                  expenseDate: '2026-12-04',
                ),
              ],
              totalAmount: 350,
            ),
          ),
          expenseSuggestionsProvider.overrideWith(
            (ref) async => const ExpenseSuggestions(
              types: ['Fuel'],
              employeeNames: ['Suresh'],
            ),
          ),
        ],
        child: const MaterialApp(home: ExpensesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fuel'), findsWidgets);
    expect(find.text('Total Expense'), findsOneWidget);
  });
}
