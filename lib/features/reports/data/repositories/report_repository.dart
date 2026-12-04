import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/report_models.dart';

/// Repository for `/api/v1/reports/*` endpoints.
class ReportRepository {
  ReportRepository(this._client);

  final ApiClient _client;

  Future<CardReportResponse> getCardReport({
    String? fromDate,
    String? toDate,
    String? customerIds,
    String? productIds,
  }) async {
    final res = await _client.get<CardReportResponse>(
      ApiEndpoints.reportsCards,
      queryParameters: {
        'fromDate': ?fromDate,
        'toDate': ?toDate,
        'customerIds': ?customerIds,
        'productIds': ?productIds,
        'format': 'json',
      },
      parser: (raw) => CardReportResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<PaymentReportResponse> getPaymentReport({
    String? fromDate,
    String? toDate,
    String? customerIds,
  }) async {
    final res = await _client.get<PaymentReportResponse>(
      ApiEndpoints.reportsPayments,
      queryParameters: {
        'fromDate': ?fromDate,
        'toDate': ?toDate,
        'customerIds': ?customerIds,
        'format': 'json',
      },
      parser: (raw) =>
          PaymentReportResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<DriverReportResponse> getDriverReport({
    String? fromDate,
    String? toDate,
    String? driverIds,
    String type = 'both',
  }) async {
    final res = await _client.get<DriverReportResponse>(
      ApiEndpoints.reportsDrivers,
      queryParameters: {
        'fromDate': ?fromDate,
        'toDate': ?toDate,
        'driverIds': ?driverIds,
        'type': type,
        'format': 'json',
      },
      parser: (raw) => DriverReportResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<Uint8List> downloadReportBytes({
    required String endpoint,
    required String format, // 'pdf' | 'csv'
    String? fromDate,
    String? toDate,
  }) {
    return _client.downloadBytes(
      endpoint,
      queryParameters: {
        'fromDate': ?fromDate,
        'toDate': ?toDate,
        'format': format,
      },
    );
  }
}

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository(ref.watch(apiClientProvider));
});
