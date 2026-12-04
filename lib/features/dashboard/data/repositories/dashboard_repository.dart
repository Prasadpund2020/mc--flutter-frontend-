import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/dashboard_models.dart';

/// Repository for `/api/v1/dashboard/*` endpoints.
class DashboardRepository {
  DashboardRepository(this._client);

  final ApiClient _client;

  Future<VendorDashboard> getVendorDashboard({
    String? fromDate,
    String? toDate,
  }) async {
    final res = await _client.get<VendorDashboard>(
      ApiEndpoints.vendorDashboard,
      queryParameters: {
        'fromDate': ?fromDate,
        'toDate': ?toDate,
      },
      parser: (raw) => VendorDashboard.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<CustomerDashboard> getCustomerDashboard() async {
    final res = await _client.get<CustomerDashboard>(
      ApiEndpoints.customerDashboard,
      parser: (raw) => CustomerDashboard.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(apiClientProvider));
});
