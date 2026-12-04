import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/network/api_client.dart';
import 'package:monthly_cards/core/network/api_endpoints.dart';
import 'package:monthly_cards/features/products/data/models/product_models.dart';
import 'package:monthly_cards/features/products/data/repositories/product_repository.dart';
import 'package:monthly_cards/features/settings/data/models/vendor_profile_models.dart';
import 'package:monthly_cards/features/settings/data/repositories/vendor_settings_repository.dart';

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
  group('Phase 3 Models', () {
    test('parses VendorProfile with nested plan and bank fields', () {
      final profile = VendorProfile.fromJson({
        'vendorId': 12,
        'name': 'Pure Drop',
        'email': 'pure@example.com',
        'contact': '9876543210',
        'contactCode': 91,
        'checkStock': true,
        'canUseCustomQrLogo': true,
        'upid': 'puredrop@upi',
        'plan': {
          'subscriptionType': 'Premium',
          'isFree': false,
          'isPaidActive': true,
          'features': {'editProfilePic': true},
        },
      });

      expect(profile.vendorId, 12);
      expect(profile.checkStock, isTrue);
      expect(profile.plan.editProfilePic, isTrue);
      expect(profile.upid, 'puredrop@upi');
    });

    test('parses ProductsListResult and ProductStockHistory', () {
      final products = ProductsListResult.fromJson({
        'active': [
          {
            'id': 5,
            'name': '20 Ltr Cool Jar',
            'unit': 'Jar',
            'unitId': 1,
            'rate': 35,
            'mrp': 20,
            'currentStock': 120,
            'defaultProduct': true,
            'status': 'active',
            'todayEmptyCans': 14,
          },
        ],
        'suspended': [],
        'summary': {'totalActiveProducts': 1, 'totalStock': 120},
      });

      expect(products.active.single.defaultProduct, isTrue);
      expect(products.totalStock, 120);

      final history = ProductStockHistory.fromJson({
        'productId': 5,
        'currentStock': 120,
        'totalAddedStock': 150,
        'entries': [
          {'id': 9, 'productId': 5, 'stock': 50, 'stockDate': '2026-12-03'},
        ],
      });

      expect(history.totalAddedStock, 150);
      expect(history.entries.single.stock, 50);
    });
  });

  group('Phase 3 Repositories', () {
    test('ProductRepository & VendorSettingsRepository call expected endpoints', () async {
      final methods = <String, String>{};
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        methods[options.path] = options.method;
        if (options.path == ApiEndpoints.products) {
          return _ok({'active': [], 'suspended': [], 'summary': {}});
        }
        if (options.path == ApiEndpoints.vendorStockSetting) {
          return _ok({'checkStock': true});
        }
        if (options.path == ApiEndpoints.productStock(5)) {
          return _ok({'currentStock': 170});
        }
        if (options.path == ApiEndpoints.productAssignAll(5)) {
          return _ok({'assignedCount': 12});
        }
        return _ok({});
      });

      final client = ApiClient(rawDio: dio);
      final prodRepo = ProductRepository(client);
      final settingsRepo = VendorSettingsRepository(client);

      final list = await prodRepo.listProducts();
      expect(list.active, isEmpty);
      expect(methods[ApiEndpoints.products], 'GET');

      final nextStock = await prodRepo.addStock(productId: 5, stock: 50);
      expect(nextStock, 170);
      expect(methods[ApiEndpoints.productStock(5)], 'POST');

      final assigned = await prodRepo.assignToAllCustomers(productId: 5);
      expect(assigned, 12);

      final stockEnabled = await settingsRepo.updateStockSetting(true);
      expect(stockEnabled, isTrue);
      expect(methods[ApiEndpoints.vendorStockSetting], 'PATCH');
    });
  });
}
