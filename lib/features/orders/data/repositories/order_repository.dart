import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/order_models.dart';

/// Repository for `/api/v1/orders/*` endpoints.
class OrderRepository {
  OrderRepository(this._client);

  final ApiClient _client;

  Future<OrdersListResponse> listOrders({
    String mode = 'upcoming',
    String? status,
    int? customerId,
    int? productId,
    String? fromDate,
    String? toDate,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await _client.get<OrdersListResponse>(
      ApiEndpoints.orders,
      queryParameters: {
        'mode': mode,
        'status': ?status,
        'customerId': ?customerId,
        'productId': ?productId,
        'fromDate': ?fromDate,
        'toDate': ?toDate,
        'page': page,
        'limit': limit,
      },
      parser: (raw) => OrdersListResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<OrderItem> getOrder(int orderId) async {
    final res = await _client.get<OrderItem>(
      ApiEndpoints.orderById(orderId),
      parser: (raw) => OrderItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<OrderItem> createOrder({
    int? customerId,
    required int productId,
    required String date,
    required num qty,
    String? address,
    String? deliveryTime,
    String? orderType,
  }) async {
    final res = await _client.post<OrderItem>(
      ApiEndpoints.orders,
      data: {
        'customerId': ?customerId,
        'productId': productId,
        'date': date,
        'qty': qty,
        'address': ?address,
        'deliveryTime': ?deliveryTime,
        'orderType': ?orderType,
      },
      parser: (raw) => OrderItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<OrderItem> updateOrder(
    int orderId, {
    String action = 'edit',
    int? productId,
    String? date,
    num? qty,
    String? address,
    String? deliveryTime,
    String? orderType,
  }) async {
    final res = await _client.patch<OrderItem>(
      ApiEndpoints.orderById(orderId),
      data: {
        'action': action,
        'productId': ?productId,
        'date': ?date,
        'qty': ?qty,
        'address': ?address,
        'deliveryTime': ?deliveryTime,
        'orderType': ?orderType,
      },
      parser: (raw) => OrderItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<OrderItem> completeOrder(int orderId) async {
    final res = await _client.post<OrderItem>(
      ApiEndpoints.completeOrder(orderId),
      parser: (raw) => OrderItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<OrderItem> remindOrder(int orderId) async {
    final res = await _client.post<OrderItem>(
      ApiEndpoints.remindOrder(orderId),
      parser: (raw) => OrderItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> cancelOrDeleteOrder(
    int orderId, {
    bool hardDelete = false,
  }) async {
    await _client.delete<Map<String, dynamic>>(
      ApiEndpoints.orderById(orderId),
      queryParameters: {
        if (hardDelete) 'hardDelete': 'true',
      },
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }
}

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(ref.watch(apiClientProvider));
});
