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

final cardReportProvider =
    FutureProvider.family<CardReportResponse, ReportRangeQuery>((ref, query) {
  return ref.watch(reportRepositoryProvider).getCardReport(
        fromDate: query.fromDate,
        toDate: query.toDate,
      );
});

final paymentReportProvider =
    FutureProvider.family<PaymentReportResponse, ReportRangeQuery>(
        (ref, query) {
  return ref.watch(reportRepositoryProvider).getPaymentReport(
        fromDate: query.fromDate,
        toDate: query.toDate,
      );
});

final driverReportProvider =
    FutureProvider.family<DriverReportResponse, ReportRangeQuery>((ref, query) {
  return ref.watch(reportRepositoryProvider).getDriverReport(
        fromDate: query.fromDate,
        toDate: query.toDate,
      );
});
