import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:monthly_cards/core/storage/local_prefs_service.dart';
import 'package:monthly_cards/core/utils/formatters.dart';
import 'package:monthly_cards/features/billing/data/models/billing_models.dart';
import 'package:monthly_cards/features/billing/presentation/invoices_screen.dart';
import 'package:monthly_cards/features/billing/presentation/statements_screen.dart';
import 'package:monthly_cards/features/billing/providers/billing_providers.dart';
import 'package:monthly_cards/features/customers/data/models/customer_models.dart';
import 'package:monthly_cards/features/customers/providers/customer_providers.dart';
import 'package:monthly_cards/features/dashboard/data/models/dashboard_models.dart';
import 'package:monthly_cards/features/dashboard/presentation/dashboard_screen.dart';
import 'package:monthly_cards/features/dashboard/providers/dashboard_providers.dart';
import 'package:monthly_cards/features/reports/data/models/report_models.dart';
import 'package:monthly_cards/features/reports/presentation/reports_screen.dart';
import 'package:monthly_cards/features/reports/providers/report_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> setupPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  testWidgets('ReportsScreen renders Daily/Monthly/Custom tabs, bar chart, summary, and downloads', (
    tester,
  ) async {
    final prefs = await setupPrefs();
    final today = Formatters.isoDate(DateTime.now());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          cardReportProvider(ReportRangeQuery(fromDate: today, toDate: today))
              .overrideWith(
            (ref) async => CardReportResponse(
              vendorName: 'Aqua Pure',
              fromDate: today,
              toDate: today,
              customers: [
                CardReportCustomerBucket(
                  customerId: 12,
                  customerName: 'Ali Mohammed',
                  sold: 15,
                  empty: 10,
                  amount: 525,
                  latestBalance: 5,
                  products: [
                    CardReportProductBucket(
                      productId: 4,
                      productName: '20 Ltr Jar',
                      entries: [
                        CardReportEntry(
                          cardId: 1,
                          date: today,
                          sold: 15,
                          empty: 10,
                          balance: 5,
                          rate: 35,
                          lineTotal: 525,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
              totalSold: 15,
              totalEmpty: 10,
              totalAmount: 525,
              totalBalance: 5,
            ),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ReportsScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Custom'), findsOneWidget);
    expect(find.text('Total Sold'), findsOneWidget);
    expect(find.text('Ali Mohammed'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Download PDF Report'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Download PDF Report'), findsOneWidget);
  });

  testWidgets('DashboardScreen displays stock, customers, and period KPIs', (
    tester,
  ) async {
    final prefs = await setupPrefs();
    final today = Formatters.isoDate(DateTime.now());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          vendorDashboardProvider(
            DashboardRangeQuery(fromDate: today, toDate: today),
          ).overrideWith(
            (ref) async => VendorDashboard(
              fromDate: today,
              toDate: today,
              totalActiveCustomers: 45,
              totalCurrentStock: 120,
              estimatedStockProfit: 1800,
              overallPendingAmount: 4200,
              periodSoldQty: 90,
              periodSaleAmount: 3150,
            ),
          ),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Active Customers'), findsOneWidget);
    expect(find.text('45'), findsOneWidget);
    expect(find.text('Current Stock'), findsOneWidget);
    expect(find.text('GST Invoices'), findsOneWidget);
  });

  testWidgets('InvoicesScreen displays generated invoice list', (tester) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          invoicesListProvider(null).overrideWith(
            (ref) async => const [
              InvoiceListItem(
                id: 5,
                invoiceNo: 101,
                financialYear: '26-27',
                invoiceDate: '2026-12-04',
                customerId: 12,
                customerName: 'Ali Mohammed',
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: InvoicesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Invoice #101 • Ali Mohammed'), findsOneWidget);
  });

  testWidgets('StatementsScreen displays opening/closing ledger and monthly breakdown', (
    tester,
  ) async {
    final prefs = await setupPrefs();
    final monthStr = DateFormat('yyyy-MM').format(DateTime.now());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          allActiveCustomersProvider.overrideWith(
            (ref) async => const [
              CustomerItem(customerId: 12, vendorId: 7, name: 'Ali Mohammed'),
            ],
          ),
          customerStatementProvider(
            StatementQuery(
              customerId: 12,
              fromMonth: monthStr,
              toMonth: monthStr,
            ),
          ).overrideWith(
            (ref) async => CustomerStatementData(
              vendorName: 'Aqua Pure',
              customerId: 12,
              customerName: 'Ali Mohammed',
              fromMonth: monthStr,
              toMonth: monthStr,
              openingBalance: 100,
              totalBilled: 700,
              totalPaid: 400,
              closingBalance: 400,
              months: [
                StatementMonthRow(
                  month: monthStr,
                  monthQty: 20,
                  monthBilled: 700,
                  monthPaid: 400,
                  runningClosingBalance: 400,
                ),
              ],
            ),
          ),
        ],
        child: const MaterialApp(home: StatementsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Opening'), findsOneWidget);
    expect(find.text('Closing'), findsWidgets);
    expect(find.text(monthStr), findsOneWidget);
  });
}
