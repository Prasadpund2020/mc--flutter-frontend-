import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/dashboard_models.dart';
import '../data/repositories/dashboard_repository.dart';

class DashboardRangeQuery {
  const DashboardRangeQuery({this.fromDate, this.toDate});

  final String? fromDate;
  final String? toDate;

  @override
  bool operator ==(Object other) =>
      other is DashboardRangeQuery &&
      other.fromDate == fromDate &&
      other.toDate == toDate;

  @override
  int get hashCode => Object.hash(fromDate, toDate);
}

final vendorDashboardProvider =
    FutureProvider.family<VendorDashboard, DashboardRangeQuery>((ref, query) {
  return ref.watch(dashboardRepositoryProvider).getVendorDashboard(
        fromDate: query.fromDate,
        toDate: query.toDate,
      );
});

final customerDashboardProvider = FutureProvider<CustomerDashboard>((ref) {
  return ref.watch(dashboardRepositoryProvider).getCustomerDashboard();
});
