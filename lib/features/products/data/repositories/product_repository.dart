import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/product_models.dart';

/// Repository for `/api/v1/products/*` endpoints.
class ProductRepository {
  ProductRepository(this._client);

  final ApiClient _client;

  Future<List<ProductUnit>> getUnits({String professionType = 'water'}) async {
    final res = await _client.get<List<ProductUnit>>(
      ApiEndpoints.productUnits,
      queryParameters: {'professionType': professionType},
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => ProductUnit.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
  }

  Future<ProductsListResult> listProducts() async {
    final res = await _client.get<ProductsListResult>(
      ApiEndpoints.products,
      parser: (raw) => ProductsListResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<VendorProduct> createProduct({
    required String name,
    required int unitId,
    required num rate,
    num? mrp,
    bool defaultProduct = false,
    required int initialStock,
  }) async {
    final res = await _client.post<VendorProduct>(
      ApiEndpoints.products,
      data: {
        'name': name.trim(),
        'unitId': unitId,
        'rate': rate,
        'mrp': ?mrp,
        'defaultProduct': defaultProduct,
        'initialStock': initialStock,
      },
      parser: (raw) => VendorProduct.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<VendorProduct> updateProduct(
    int productId, {
    String? name,
    int? unitId,
    num? rate,
    num? mrp,
    bool? defaultProduct,
  }) async {
    final res = await _client.patch<VendorProduct>(
      ApiEndpoints.productById(productId),
      data: {
        'name': ?name?.trim(),
        'unitId': ?unitId,
        'rate': ?rate,
        'mrp': ?mrp,
        'defaultProduct': ?defaultProduct,
      },
      parser: (raw) => VendorProduct.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> updateProductStatus({
    required int productId,
    required String status, // 'active' | 'suspend' | 'removed'
  }) async {
    await _client.patch<void>(
      ApiEndpoints.productStatus(productId),
      data: {'status': status},
      parser: (_) {},
    );
  }

  Future<int> assignToAllCustomers({
    required int productId,
    num deposit = 0,
    int dispenser = 0,
    int balance = 0,
  }) async {
    final res = await _client.post<int>(
      ApiEndpoints.productAssignAll(productId),
      data: {
        'deposit': deposit,
        'dispenser': dispenser,
        'balance': balance,
      },
      parser: (raw) =>
          ((raw as Map<String, dynamic>)['assignedCount'] as num?)?.toInt() ?? 0,
    );
    return res.data;
  }

  Future<ProductStockHistory> getStockHistory(int productId) async {
    final res = await _client.get<ProductStockHistory>(
      ApiEndpoints.productStock(productId),
      parser: (raw) =>
          ProductStockHistory.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<int> addStock({
    required int productId,
    required int stock,
    String? stockDate,
  }) async {
    final res = await _client.post<int>(
      ApiEndpoints.productStock(productId),
      data: {
        'stock': stock,
        'stockDate': ?stockDate,
      },
      parser: (raw) =>
          ((raw as Map<String, dynamic>)['currentStock'] as num?)?.toInt() ?? 0,
    );
    return res.data;
  }

  Future<int> updateStockEntry({
    required int productId,
    required int stockId,
    required int stock,
    String? stockDate,
  }) async {
    final res = await _client.patch<int>(
      ApiEndpoints.productStockEntry(productId, stockId),
      data: {
        'stock': stock,
        'stockDate': ?stockDate,
      },
      parser: (raw) =>
          ((raw as Map<String, dynamic>)['currentStock'] as num?)?.toInt() ?? 0,
    );
    return res.data;
  }

  Future<int> deleteStockEntry({
    required int productId,
    required int stockId,
  }) async {
    final res = await _client.delete<int>(
      ApiEndpoints.productStockEntry(productId, stockId),
      parser: (raw) =>
          ((raw as Map<String, dynamic>)['currentStock'] as num?)?.toInt() ?? 0,
    );
    return res.data;
  }
}

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(ref.watch(apiClientProvider)),
);
