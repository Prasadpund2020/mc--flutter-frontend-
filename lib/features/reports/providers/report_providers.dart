import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/report_models.dart';
import '../data/repositories/report_repository.dart';

class ReportRangeQuery {
  const ReportRangeQuery({required this.fromDate, required this.toDate});

  final String fromDate;
  final String toDate;

  @override
  bool operator ==(Object other) =>
      other is ReportRangeQuery &&
      other.fromDate == fromDate &&
      other.toDate == toDate;

  @override
  int get hashCode => Object.hash(fromDate, toDate);
}

final cardReportProvider = FutureProvider.autoDispose
    .family<CardReportResponse, ReportRangeQuery>((ref, query) {
      watchChanges(ref, const [
        Change.delivery,
        Change.customer,
        Change.driver,
        Change.product,
      ]);
      return ref
          .watch(reportRepositoryProvider)
          .getCardReport(fromDate: query.fromDate, toDate: query.toDate);
    });

final paymentReportProvider = FutureProvider.autoDispose
    .family<PaymentReportResponse, ReportRangeQuery>((ref, query) {
      watchChanges(ref, const [
        Change.payment,
        Change.delivery,
        Change.customer,
        Change.driver,
      ]);
      return ref
          .watch(reportRepositoryProvider)
          .getPaymentReport(fromDate: query.fromDate, toDate: query.toDate);
    });

final driverReportProvider = FutureProvider.autoDispose
    .family<DriverReportResponse, ReportRangeQuery>((ref, query) {
      watchChanges(ref, const [
        Change.payment,
        Change.delivery,
        Change.customer,
        Change.driver,
      ]);
      return ref
          .watch(reportRepositoryProvider)
          .getDriverReport(fromDate: query.fromDate, toDate: query.toDate);
    });
