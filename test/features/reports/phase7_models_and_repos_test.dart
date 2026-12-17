import 'dart:io';
import 'package:monthly_cards/core/network/api_exception.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/network/api_client.dart';
import 'package:monthly_cards/core/network/api_endpoints.dart';
import 'package:monthly_cards/features/billing/data/models/billing_models.dart';
import 'package:monthly_cards/features/billing/data/repositories/billing_repository.dart';
import 'package:monthly_cards/features/dashboard/data/models/dashboard_models.dart';
import 'package:monthly_cards/features/dashboard/data/repositories/dashboard_repository.dart';
import 'package:monthly_cards/features/reports/data/models/report_models.dart';
import 'package:monthly_cards/features/reports/data/repositories/report_repository.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _ok(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode({'success': true, 'data': data}),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  test('file downloads preserve the PDF limit error and stream the summary to disk', () async {
    final dir = await Directory.systemTemp.createTemp('report-download-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/report.part');
    final dio = Dio(BaseOptions(receiveTimeout: const Duration(seconds: 25)));
    dio.httpClientAdapter = _StubAdapter((options) async {
      expect(options.receiveTimeout, const Duration(seconds: 90));
      expect(options.responseType, ResponseType.stream);
      expect(options.queryParameters['fromDate'], '2026-01-01');
      if (options.queryParameters['summary'] == 'true') {
        return ResponseBody.fromString('%PDF-example', 200);
      }
      return ResponseBody.fromString(
        '{"error":{"message":"Large report","details":{"code":"PDF_ROW_LIMIT"}}}',
        422, headers: {'content-type': ['application/json']},
      );
    });
    final repo = ReportRepository(ApiClient(rawDio: dio));
    Future<void> run(bool summary) => repo.downloadReport(
      target: file.path, endpoint: ApiEndpoints.reportsCards, format: 'pdf',
      fromDate: '2026-01-01', summary: summary,
    );
    await expectLater(run(false), throwsA(isA<ApiException>().having(
      (e) => e.details['code'], 'code', 'PDF_ROW_LIMIT')));
    expect(await file.exists(), isFalse);
    await run(true);
    expect(await file.readAsString(), '%PDF-example');
    expect(dio.options.receiveTimeout, const Duration(seconds: 25));
  });

  group('Phase 7 Models', () {
    test('VendorDashboard & CustomerDashboard parse metrics accurately', () {
      final vendor = VendorDashboard.fromJson({
        'currency': 'INR',
        'range': {'fromDate': '2026-12-01', 'toDate': '2026-12-04'},
        'stock': {
          'totalCurrentStock': 120,
          'stockPurchaseValue': 2400,
          'stockSaleValue': 4200,
          'estimatedStockProfit': 1800,
        },
        'customers': {'totalActiveCustomers': 45, 'newCustomersInRange': 3},
        'sales': {
          'periodSoldQty': 90,
          'periodSaleAmount': 3150,
          'periodProfit': 720,
          'periodPaymentReceived': 2500,
          'periodPendingAmount': 650,
          'overallPendingAmount': 4200,
        },
        'operations': {'periodExpenseAmount': 400, 'todayPendingOrders': 6},
      });
      expect(vendor.totalCurrentStock, 120);
      expect(vendor.estimatedStockProfit, 1800);
      expect(vendor.overallPendingAmount, 4200);
      expect(vendor.todayPendingOrders, 6);

      final cust = CustomerDashboard.fromJson({
        'customerId': 12,
        'name': 'Ali Mohammed',
        'today': '2026-12-04',
        'financials': {'totalPurchase': 900, 'totalPaid': 500, 'pendingAmount': 400},
        'bottles': {'bottleBalance': 5, 'totalDeposit': 500, 'totalDispenser': 1},
        'todayActivity': {'todayDeliveredQty': 2, 'upcomingPendingOrders': 1},
      });
      expect(cust.pendingAmount, 400);
      expect(cust.bottleBalance, 5);
    });

    test('CardReportResponse computes bar chart points & grand totals', () {
      final report = CardReportResponse.fromJson({
        'vendorName': 'Aqua Pure',
        'range': {'fromDate': '2026-12-01', 'toDate': '2026-12-04'},
        'customers': [
          {
            'customerId': 12,
            'customerName': 'Ali Mohammed',
            'products': [
              {
                'productId': 4,
                'productName': '20 Ltr Jar',
                'entries': [
                  {
                    'cardId': 1,
                    'date': '2026-12-01',
                    'sold': 10,
                    'empty': 8,
                    'balance': 4,
                    'rate': 35,
                    'lineTotal': 350,
                  },
                  {
                    'cardId': 2,
                    'date': '2026-12-02',
                    'sold': 15,
                    'empty': 12,
                    'balance': 7,
                    'rate': 35,
                    'lineTotal': 525,
                  },
                ],
                'totals': {'sold': 25, 'empty': 20, 'amount': 875, 'latestBalance': 7},
              },
            ],
            'totals': {'sold': 25, 'empty': 20, 'amount': 875, 'latestBalance': 7},
          },
        ],
        'grandTotals': {'sold': 25, 'empty': 20, 'amount': 875, 'balance': 7},
      });

      final points = report.buildChartPoints();
      expect(points.length, 2);
      expect(points[0].value, 10);
      expect(points[1].value, 15);
      expect(report.totalAmount, 875);
    });

    test('InvoicePreviewData & CustomerStatementData parse GST & running balance', () {
      final preview = InvoicePreviewData.fromJson({
        'vendor': {'name': 'Aqua Pure', 'gst': '27ABCDE1234F1Z5'},
        'customer': {'customerId': 12, 'name': 'Ali Mohammed'},
        'includeGst': true,
        'lineItems': [
          {'srNo': 1, 'productId': 4, 'productName': '20 Ltr Jar', 'qty': 10, 'rate': 35, 'amount': 350},
        ],
        'taxBreakdown': [
          {'gstPercent': 18, 'halfPercent': 9, 'taxableAmount': 350, 'sgstAmount': 31.5, 'cgstAmount': 31.5},
        ],
        'totals': {'totalQty': 10, 'subtotal': 350, 'totalTax': 63, 'grandTotal': 413},
      });
      expect(preview.grandTotal, 413);
      expect(preview.taxBreakdown.single.sgstAmount, 31.5);

      final stmt = CustomerStatementData.fromJson({
        'vendor': {'name': 'Aqua Pure'},
        'customer': {'customerId': 12, 'name': 'Ali Mohammed'},
        'range': {'fromMonth': '2026-11', 'toMonth': '2026-12'},
        'openingBalance': 100,
        'months': [
          {'month': '2026-12', 'monthQty': 20, 'monthBilled': 700, 'monthPaid': 400, 'runningClosingBalance': 400},
        ],
        'summary': {'totalQty': 20, 'totalBilled': 700, 'totalPaid': 400, 'closingBalance': 400},
      });
      expect(stmt.closingBalance, 400);
      expect(stmt.months.single.monthPaid, 400);
    });
  });

  group('Phase 7 Repositories', () {
    test('DashboardRepository, ReportRepository & BillingRepository hit expected endpoints', () async {
      final calls = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        calls.add('${options.method} ${options.path}');
        if (options.path == ApiEndpoints.vendorDashboard) {
          return _ok({'range': {'fromDate': '2026-12-04', 'toDate': '2026-12-04'}});
        }
        if (options.path == ApiEndpoints.reportsCards) {
          return _ok({'range': {'fromDate': '2026-12-04', 'toDate': '2026-12-04'}, 'grandTotals': const {}});
        }
        if (options.path == ApiEndpoints.invoices && options.method == 'GET') {
          return _ok({'items': const []});
        }
        return _ok({
          'vendor': {'name': 'Aqua'},
          'customer': {'customerId': 12, 'name': 'Ali'},
          'range': {'fromMonth': '2026-12', 'toMonth': '2026-12'},
          'summary': const {},
        });
      });

      final client = ApiClient(rawDio: dio);
      await DashboardRepository(client).getVendorDashboard(fromDate: '2026-12-04');
      await ReportRepository(client).getCardReport(fromDate: '2026-12-04');
      await BillingRepository(client).listInvoices();
      await BillingRepository(client).getCustomerStatement(customerId: 12);

      expect(calls, [
        'GET ${ApiEndpoints.vendorDashboard}',
        'GET ${ApiEndpoints.reportsCards}',
        'GET ${ApiEndpoints.invoices}',
        'GET ${ApiEndpoints.customerStatement(12)}',
      ]);
    });
  });
}
