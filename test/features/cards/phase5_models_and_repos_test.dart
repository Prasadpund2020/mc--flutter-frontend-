import '../../core/operation_store.dart';
import 'package:monthly_cards/core/services/pending_save.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/network/api_client.dart';
import 'package:monthly_cards/core/network/api_endpoints.dart';
import 'package:monthly_cards/features/cards/data/models/card_models.dart';
import 'package:monthly_cards/features/cards/data/repositories/card_repository.dart';
import 'package:monthly_cards/features/orders/data/models/order_models.dart';
import 'package:monthly_cards/features/orders/data/repositories/order_repository.dart';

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
  test('GST is rounded by component and the recorded gross total wins', () {
    final quote = CardEntryPreview.fromJson({'rate': 20, 'gstPercent': 18});
    expect(quote.totalFor(5), 118);
    expect(quote.taxFor(5), 18);
    expect(CardEntryPreview.fromJson({'rate': 0.25, 'gstPercent': 18}).taxFor(1), 0.04);
    expect(CardEntryItem.fromJson({'purchaseCan': 5, 'rate': 20, 'lineTotal': 118}).amount, 118);
  });
  group('Phase 5 Models', () {
    test('CardEntryPreview computes live projected balance', () {
      final preview = CardEntryPreview.fromJson({
        'customerId': 12,
        'customerName': 'Ali Mohammed',
        'productId': 4,
        'productName': 'Normal 20 Ltr Jar',
        'rate': 35,
        'returnable': 'yes',
        'previousBottleBalance': 6,
        'checkStock': 'yes',
        'currentStock': 48,
        'pendingOrderQty': 2,
      });

      expect(preview.returnable, isTrue);
      expect(preview.checkStock, isTrue);
      expect(preview.projectedBalance(sold: 3, empty: 1), 8);

      final nonReturnable = CardEntryPreview.fromJson({
        'customerId': 12,
        'productId': 5,
        'returnable': 'no',
        'previousBottleBalance': 0,
      });
      expect(nonReturnable.returnable, isFalse);
      expect(nonReturnable.projectedBalance(sold: 5, empty: 2), 0);
    });

    test('MonthlyCardResponse & OrderItem parse full backend payload', () {
      final monthly = MonthlyCardResponse.fromJson({
        'customer': {'id': 12, 'name': 'Ali Mohammed', 'contact': '9876543210'},
        'product': {
          'id': 4,
          'name': '20 Ltr Jar',
          'returnable': 'yes',
          'columns': ['Date', 'Sold', 'Empty', 'Balance'],
        },
        'period': {'year': 2026, 'month': 12},
        'items': [
          {
            'cardId': 900,
            'customerId': 12,
            'productId': 4,
            'productName': '20 Ltr Jar',
            'date': '2026-12-01',
            'time': '08:30 AM',
            'purchaseCan': 2,
            'emptyCan': 1,
            'balanceCan': 8,
            'rate': 35,
            'amount': 70,
            'returnable': 'yes',
            'deliveredBy': 'Ravi Driver',
            'canEdit': true,
          },
        ],
        'totals': {
          'sold': 2,
          'empty': 1,
          'amount': 70,
          'latestBalance': 8,
        },
      });

      expect(monthly.customerName, 'Ali Mohammed');
      expect(monthly.items.single.deliveredBy, 'Ravi Driver');
      expect(monthly.items.single.canEdit, isTrue);
      expect(monthly.totals.latestBalance, 8);

      final order = OrderItem.fromJson({
        'id': 55,
        'customerId': 12,
        'customerName': 'Ali Mohammed',
        'productId': 4,
        'productName': '20 Ltr Jar',
        'date': '2026-12-05',
        'qty': 4,
        'status': 'pending',
        'placedBy': 'customer',
        'placedByName': 'Ali Mohammed',
        'deliveryTime': 'Morning',
        'orderType': 'Event',
        'permissions': {
          'canEdit': true,
          'canCancel': true,
          'canPostpone': true,
          'canComplete': true,
          'canRemind': false,
        },
      });

      expect(order.isPending, isTrue);
      expect(order.permissions.canComplete, isTrue);
      expect(order.permissions.canPostpone, isTrue);
    });
  });

  group('Phase 5 Repositories', () {
    test('CardRepository calls /cards, /cards/preview, and /cards/:id', () async {
      final calls = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        calls.add('${options.method} ${options.path}');
        if (options.path == ApiEndpoints.cards && options.method == 'GET') {
          return _ok({
            'items': const [],
            'summary': {'totalPurchaseCan': 10, 'totalEmptyCan': 4, 'totalAmount': 350},
            'pagination': {'total': 0, 'page': 1, 'limit': 50},
          });
        }
        if (options.path == ApiEndpoints.cardsPreview) {
          return _ok({
            'customerId': 12,
            'customerName': 'Ali',
            'productId': 4,
            'productName': 'Jar',
            'rate': 35,
            'returnable': 'yes',
            'previousBottleBalance': 6,
            'pendingOrders': [{'id': 55, 'qty': 2, 'deliveryTime': '09:00:00'}],
          });
        }
        if (options.path.startsWith('/payments/operations/') && options.method == 'POST') {
          expect(options.data['card']['orderId'], 55);
          return _ok({'result':{'card':{
            'cardId': 99,
            'customerId': 12,
            'productId': 4,
            'productName': 'Jar',
            'date': '2026-12-04',
            'purchaseCan': 2,
            'emptyCan': 1,
            'balanceCan': 7,
            'rate': 35,
            'amount': 70,
          }}}, statusCode: 201);
        }
        return _ok({'cardId': 99, 'deleted': true});
      });

      final client = ApiClient(rawDio: dio);
      final repo = CardRepository(client, PendingSave(client,MemoryOperationStore(),'test',(_){}));
      final daily = await repo.listDailyCards(date: '2026-12-04');
      expect(daily.summary.totalAmount, 350);

      final preview = await repo.getPreview(customerId: 12, productId: 4);
      expect(preview.previousBottleBalance, 6);

      expect(preview.pendingOrders.single.qty, 2);
      final created = await repo.createCardEntry(
        orderId: preview.pendingOrders.single.id,
        customerId: 12,
        productId: 4,
        purchaseCan: 2,
        emptyCan: 1,
      );
      expect(created.cardId, 99);
      expect(calls, [
        'GET ${ApiEndpoints.cards}',
        'GET ${ApiEndpoints.cardsPreview}',
        startsWith('POST /payments/operations/'),
      ]);
    });

    test('OrderRepository handles list, postpone, and remind', () async {
      final calls = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        calls.add('${options.method} ${options.path}');
        if (options.path == ApiEndpoints.orders) {
          return _ok({'items': const [], 'pagination': {'total': 0}});
        }
        return _ok({
          'id': 55,
          'customerId': 12,
          'productId': 4,
          'productName': 'Jar',
          'date': '2026-12-05',
          'qty': 4,
          'status': 'pending',
        });
      });

      final repo = OrderRepository(ApiClient(rawDio: dio));
      final list = await repo.listOrders(mode: 'upcoming');
      expect(list.items, isEmpty);

      await repo.updateOrder(55, action: 'postpone', date: '2026-12-06');
      await repo.remindOrder(55);

      expect(calls, [
        'GET ${ApiEndpoints.orders}',
        'PATCH ${ApiEndpoints.orderById(55)}',
        'POST ${ApiEndpoints.remindOrder(55)}',
      ]);
    });
  });
}
