import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/billing_models.dart';

/// Repository for `/api/v1/invoices/*` & `/api/v1/statements/*`.
class BillingRepository {
  BillingRepository(this._client);

  final ApiClient _client;

  Future<NextInvoiceNumberInfo> getNextInvoiceNumber({String? date}) async {
    final res = await _client.get<NextInvoiceNumberInfo>(
      ApiEndpoints.nextInvoiceNumber,
      queryParameters: {'date': ?date},
      parser: (raw) =>
          NextInvoiceNumberInfo.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<List<InvoiceListItem>> listInvoices({int? customerId}) async {
    final res = await _client.get<List<InvoiceListItem>>(
      ApiEndpoints.invoices,
      queryParameters: {
        'customerId': ?customerId,
        'limit': 100,
      },
      parser: (raw) {
        final items =
            (raw as Map<String, dynamic>)['items'] as List<dynamic>? ?? const [];
        return items
            .map((e) => InvoiceListItem.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
    return res.data;
  }

  Future<InvoicePreviewData> previewInvoice({
    int? customerId,
    required String fromDate,
    String? toDate,
    String? productIds,
    bool includeGst = false,
  }) async {
    final res = await _client.get<InvoicePreviewData>(
      ApiEndpoints.invoicePreview,
      queryParameters: {
        'customerId': ?customerId,
        'fromDate': fromDate,
        'toDate': ?toDate,
        if (productIds != null && productIds.isNotEmpty) 'productIds': productIds,
        'includeGst': includeGst ? 'true' : 'false',
      },
      parser: (raw) =>
          InvoicePreviewData.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<InvoicePreviewData> createInvoice({
    required int customerId,
    required String fromDate,
    String? toDate,
    String? productIds,
    bool includeGst = false,
    int? invoiceNo,
    String? invoiceDate,
    String? customerGst,
  }) async {
    final res = await _client.post<InvoicePreviewData>(
      ApiEndpoints.invoices,
      data: {
        'customerId': customerId,
        'fromDate': fromDate,
        'toDate': ?toDate,
        if (productIds != null && productIds.isNotEmpty) 'productIds': productIds,
        'includeGst': includeGst,
        'invoiceNo': ?invoiceNo,
        'invoiceDate': ?invoiceDate,
        if (customerGst != null && customerGst.trim().isNotEmpty)
          'customerGst': customerGst.trim(),
      },
      parser: (raw) =>
          InvoicePreviewData.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<Uint8List> downloadInvoicePdf(int invoiceId) {
    return _client.downloadBytes(ApiEndpoints.invoicePdf(invoiceId));
  }

  Future<CustomerStatementData> getCustomerStatement({
    required int customerId,
    String? fromMonth,
    String? toMonth,
  }) async {
    final res = await _client.get<CustomerStatementData>(
      ApiEndpoints.customerStatement(customerId),
      queryParameters: {
        'fromMonth': ?fromMonth,
        'toMonth': ?toMonth,
        'format': 'json',
      },
      parser: (raw) =>
          CustomerStatementData.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> downloadCustomerStatementPdf({
    required String target,
    required int customerId,
    String? fromMonth,
    String? toMonth,
  }) {
    return _client.downloadToFile(
      ApiEndpoints.customerStatement(customerId), target,
      queryParameters: {
        'fromMonth': ?fromMonth,
        'toMonth': ?toMonth,
        'format': 'pdf',
      },
    );
  }
}

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  return BillingRepository(ref.watch(apiClientProvider));
});
