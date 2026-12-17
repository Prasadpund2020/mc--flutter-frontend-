import '../../../core/services/data_changes.dart';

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

final vendorDashboardProvider = FutureProvider.autoDispose
    .family<VendorDashboard, DashboardRangeQuery>((ref, query) {
      watchChanges(ref, const [
        Change.payment,
        Change.delivery,
        Change.customer,
        Change.expense,
        Change.order,
        Change.product,
        Change.driver,
      ]);
      return ref
          .watch(dashboardRepositoryProvider)
          .getVendorDashboard(fromDate: query.fromDate, toDate: query.toDate);
    });

final customerDashboardProvider = FutureProvider.autoDispose<CustomerDashboard>(
  (ref) {
    watchChanges(ref, const [Change.payment, Change.delivery, Change.customer]);
    return ref.watch(dashboardRepositoryProvider).getCustomerDashboard();
  },
);
