import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/network/api_client.dart';
import 'package:monthly_cards/core/network/api_endpoints.dart';
import 'package:monthly_cards/features/customers/data/models/customer_models.dart';
import 'package:monthly_cards/features/customers/data/repositories/customer_repository.dart';
import 'package:monthly_cards/features/drivers/data/models/driver_models.dart';
import 'package:monthly_cards/features/drivers/data/repositories/driver_repository.dart';
import 'package:monthly_cards/features/routes/data/models/route_models.dart';
import 'package:monthly_cards/features/routes/data/repositories/route_repository.dart';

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
  group('Phase 4 Models', () {
    test('parses CustomerItem with nested CustomerSummary', () {
      final item = CustomerItem.fromJson({
        'customerId': 101,
        'vendorId': 7,
        'name': 'Ali Mohammed',
        'contact': '9876543210',
        'eventCustomer': false,
        'status': 'active',
        'summary': {
          'todaySold': 2,
          'todayEmpty': 1,
          'bottleBalance': 4,
          'paymentStatus': 'pending',
          'paymentBalance': 450,
          'deposit': 500,
          'dispenser': 1,
        },
      });

      expect(item.customerId, 101);
      expect(item.summary?.bottleBalance, 4);
      expect(item.summary?.paymentBalance, 450);
    });

    test('parses DriverItem and RouteDeliverySheet', () {
      final driver = DriverItem.fromJson({
        'id': 3,
        'vendorId': 7,
        'name': 'Suresh',
        'contact': '9123456789',
        'uncollectedAmount': 1200,
      });
      expect(driver.uncollectedAmount, 1200);

      final sheet = RouteDeliverySheet.fromJson({
        'routeId': 8,
        'name': 'Morning East',
        'customers': [
          {
            'customerId': 101,
            'position': 1,
            'name': 'Ali Mohammed',
            'summary': {'todaySold': 2, 'todayEmpty': 2, 'bottleBalance': 3},
          },
        ],
        'totals': {'sold': 2, 'empty': 2, 'bottleBalance': 3},
      });
      expect(sheet.totalBottleBalance, 3);
      expect(sheet.customers.single.position, 1);
    });
  });

  group('Phase 4 Repositories', () {
    test('CustomerRepository, DriverRepository & RouteRepository call expected endpoints', () async {
      final paths = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        paths.add('${options.method} ${options.path}');
        if (options.path == ApiEndpoints.customers) {
          return _ok([]);
        }
        if (options.path == ApiEndpoints.customerQr(101)) {
          return _ok({
            'customerId': 101,
            'customerName': 'Ali Mohammed',
            'qrPayload': 'Ali Mohammed/101',
          });
        }
        if (options.path == ApiEndpoints.drivers) {
          return _ok([]);
        }
        if (options.path == ApiEndpoints.routes && options.method == 'POST') {
          return _ok({
            'routeId': 9,
            'name': 'West Zone',
            'customerCount': 1,
            'customerIds': [101],
          });
        }
        return _ok({});
      });

      final client = ApiClient(rawDio: dio);
      final custRepo = CustomerRepository(client);
      final driverRepo = DriverRepository(client);
      final routeRepo = RouteRepository(client);

      await custRepo.listCustomers();
      final qr = await custRepo.getCustomerQr(101);
      expect(qr.qrPayload, 'Ali Mohammed/101');

      await driverRepo.listDrivers();
      final route = await routeRepo.createRoute(
        name: 'West Zone',
        customerIds: [101],
      );
      expect(route.name, 'West Zone');
      expect(paths, contains('GET /customers/101/qr'));
      expect(paths, contains('GET /drivers'));
      expect(paths, contains('POST /routes'));
    });
  });
}
