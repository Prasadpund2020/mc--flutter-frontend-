import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/route_models.dart';

/// Repository for `/api/v1/routes/*` endpoints.
class RouteRepository {
  RouteRepository(this._client);

  final ApiClient _client;

  Future<List<RouteItem>> listRoutes() async {
    final res = await _client.get<List<RouteItem>>(
      ApiEndpoints.routes,
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => RouteItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
  }

  Future<RouteItem> createRoute({
    required String name,
    List<int> customerIds = const [],
  }) async {
    final res = await _client.post<RouteItem>(
      ApiEndpoints.routes,
      data: {
        'name': name.trim(),
        'customerIds': customerIds,
      },
      parser: (raw) => RouteItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<RouteItem> updateRoute(
    int routeId, {
    String? name,
    List<int>? customerIds,
  }) async {
    final res = await _client.patch<RouteItem>(
      ApiEndpoints.routeById(routeId),
      data: {
        'name': ?name?.trim(),
        'customerIds': ?customerIds,
      },
      parser: (raw) => RouteItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> deleteRoute(int routeId) async {
    await _client.delete<void>(
      ApiEndpoints.routeById(routeId),
      parser: (_) {},
    );
  }

  Future<RouteDeliverySheet> getDeliverySheet(int routeId) async {
    final res = await _client.get<RouteDeliverySheet>(
      ApiEndpoints.routeCustomers(routeId),
      parser: (raw) => RouteDeliverySheet.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> removeCustomerFromRoute({
    required int routeId,
    required int customerId,
  }) async {
    await _client.delete<void>(
      ApiEndpoints.routeCustomerEntry(routeId, customerId),
      parser: (_) {},
    );
  }
}

final routeRepositoryProvider = Provider<RouteRepository>(
  (ref) => RouteRepository(ref.watch(apiClientProvider)),
);
