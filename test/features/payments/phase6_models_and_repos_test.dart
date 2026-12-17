import '../../core/operation_store.dart';
import 'package:monthly_cards/core/services/pending_save.dart';
import 'package:monthly_cards/features/payments/presentation/payment_export_sheet.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/network/api_client.dart';
import 'package:monthly_cards/core/network/api_endpoints.dart';
import 'package:monthly_cards/features/assets_tracking/data/models/asset_models.dart';
import 'package:monthly_cards/features/assets_tracking/data/repositories/asset_repository.dart';
import 'package:monthly_cards/features/expenses/data/models/expense_models.dart';
import 'package:monthly_cards/features/expenses/data/repositories/expense_repository.dart';
import 'package:monthly_cards/features/payments/data/models/payment_models.dart';
import 'package:monthly_cards/features/payments/data/repositories/payment_repository.dart';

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
  test('collection ranges include leap days and stop at today', () {
    final today = DateTime(2026, 12, 15);
    final feb = PaymentPeriod.monthly.range(DateTime(2024, 2, 10), today);
    expect(feb.start, DateTime(2024, 2));
    expect(feb.end, DateTime(2024, 2, 29));
    expect(PaymentPeriod.yearly.range(today, today).end, today);
    expect(PaymentPeriod.yearly.range(feb.start, today).end, DateTime(2024, 12, 31));
    expect(PaymentPeriod.daily.range(today, today).start, today);
  });

  test('payment ledger accepts a raw CSV attachment without a JSON envelope', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
    final bytes = utf8.encode('Customer,Amount\nAli,400');
    dio.httpClientAdapter = _StubAdapter((options) async {
      expect(options.path, ApiEndpoints.paymentsExport);
      expect(options.responseType, ResponseType.bytes);
      return ResponseBody.fromBytes(bytes, 200, headers: {
        Headers.contentTypeHeader: ['text/csv; charset=utf-8'],
      });
    });
    expect(await PaymentRepository(ApiClient(rawDio: dio)).exportCsv(), bytes);
  });

  group('Phase 6 Models', () {
    test('PaymentSummaryResponse & CustomerPaymentHistoryResponse parse ledger', () {
      final summary = PaymentSummaryResponse.fromJson({
        'upiId': 'shop@upi',
        'items': [
          {
            'customerId': 12,
            'name': 'Ali Mohammed',
            'totalPurchase': 1200,
            'totalPaid': 800,
            'netBalance': 400,
            'balanceStatus': 'due',
            'pendingAmount': 400,
            'advanceAmount': 0,
          },
        ],
        'totals': {
          'totalPurchase': 1200,
          'totalPaid': 800,
          'totalDueAmount': 400,
          'totalAdvanceAmount': 0,
          'netReceivable': 400,
        },
      });
      expect(summary.upiId, 'shop@upi');
      expect(summary.items.single.isDue, isTrue);
      expect(summary.totals.netReceivable, 400);

      final history = CustomerPaymentHistoryResponse.fromJson({
        'customer': {'customerId': 12, 'name': 'Ali Mohammed'},
        'monthlyLedger': {
          'year': 2026,
          'month': 12,
          'openingBalance': 100,
          'monthPurchase': 700,
          'monthPaid': 400,
          'closingBalance': 400,
        },
        'overallSummary': {'totalPaid': 800, 'pendingAmount': 400, 'balanceStatus': 'due'},
        'items': [
          {
            'paymentId': 77,
            'customerId': 12,
            'amount': 400,
            'date': '2026-12-03',
            'paymentMode': 'upi',
            'canEdit': true,
            'canDelete': true,
          },
        ],
      });
      expect(history.monthlyLedger.closingBalance, 400);
      expect(history.items.single.canEdit, isTrue);
    });

    test('CustomerAssetsResponse & ExpensesListResponse parse summaries', () {
      final deposits = CustomerAssetsResponse.fromJson({
        'items': [
          {
            'id': 5,
            'customerId': 12,
            'customerName': 'Ali Mohammed',
            'productId': 4,
            'productName': '20 Ltr Jar',
            'deposit': 500,
            'dispenser': 2,
          },
        ],
        'summary': {'totalRecords': 1, 'totalDeposit': 500, 'totalDispensers': 2},
      });
      expect(deposits.totalDeposit, 500);
      expect(deposits.items.single.dispenser, 2);

      final expenses = ExpensesListResponse.fromJson({
        'items': [
          {
            'id': 3,
            'type': 'Fuel',
            'employeeName': 'Ramesh',
            'amount': 350,
            'expenseDate': '2026-12-04',
          },
        ],
        'summary': {'totalAmount': 350},
      });
      expect(expenses.totalAmount, 350);
      expect(expenses.items.single.employeeName, 'Ramesh');
    });
  });

  group('Phase 6 Repositories', () {
    test('PaymentRepository executes UPI link, summary, and record endpoints', () async {
      final calls = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        calls.add('${options.method} ${options.path}');
        if (options.path == ApiEndpoints.paymentsSummary) {
          return _ok({'items': const [], 'totals': const {}});
        }
        if (options.path == ApiEndpoints.paymentsUpiId) {
          return _ok({'upiId': 'vendor@upi'});
        }
        if (options.path == ApiEndpoints.paymentLinks) {
          return _ok({
            'code': 'abc12345',
            'upiUri': 'upi://pay?cu=INR&pa=vendor@upi&am=400',
            'upiId': 'vendor@upi',
          }, statusCode: 201);
        }
        expect(options.data['payment']['paymentMode'], 'upi');
        expect(options.data['payment']['paymentText'], 'REF123');
        return _ok({'result':{'payment':{
          'paymentMode': options.data['payment']['paymentMode'],
          'paymentText': options.data['payment']['paymentText'],
          'paymentId': 88,
          'customerId': 12,
          'amount': 400,
          'date': '2026-12-04',
        }}}, statusCode: 201);
      });

      final client = ApiClient(rawDio: dio);
      final repo = PaymentRepository(client, PendingSave(client,MemoryOperationStore(),'test',(_){}));
      await repo.getSummary();
      final upi = await repo.updateUpiId('vendor@upi');
      expect(upi, 'vendor@upi');

      final link = await repo.createPaymentLink(customerId: 12, amount: 400);
      expect(link.upiUri, contains('upi://pay?'));

      final pay = await repo.createPayment(
        customerId: 12, amount: 400, paymentMode: 'upi', paymentText: 'REF123',
      );
      expect(pay.paymentMode, 'upi');
      expect(pay.paymentText, 'REF123');
      expect(pay.paymentId, 88);

      expect(calls, [
        'GET ${ApiEndpoints.paymentsSummary}',
        'PUT ${ApiEndpoints.paymentsUpiId}',
        'POST ${ApiEndpoints.paymentLinks}',
        startsWith('POST /payments/operations/'),
      ]);
    });

    test('AssetRepository & ExpenseRepository hit deposits, dispensers, expenses', () async {
      final calls = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        calls.add('${options.method} ${options.path}');
        if (options.path == ApiEndpoints.expenseSuggestions) {
          return _ok({'types': ['Fuel'], 'employeeNames': ['Ramesh']});
        }
        if (options.path == ApiEndpoints.expenses && options.method == 'POST') {
          return _ok({
            'id': 9,
            'type': 'Fuel',
            'amount': 200,
            'expenseDate': '2026-12-04',
          }, statusCode: 201);
        }
        return _ok({'items': const [], 'summary': const {}});
      });

      final client = ApiClient(rawDio: dio);
      final assets = AssetRepository(client);
      final expenses = ExpenseRepository(client);

      await assets.listDeposits();
      await assets.returnDeposit(5);
      await assets.collectDispenser(6);
      final sugg = await expenses.getSuggestions();
      expect(sugg.types, ['Fuel']);
      await expenses.createExpense(type: 'Fuel', amount: 200);

      expect(calls, [
        'GET ${ApiEndpoints.deposits}',
        'POST ${ApiEndpoints.returnDeposit(5)}',
        'POST ${ApiEndpoints.collectDispenser(6)}',
        'GET ${ApiEndpoints.expenseSuggestions}',
        'POST ${ApiEndpoints.expenses}',
      ]);
    });
  });
}
