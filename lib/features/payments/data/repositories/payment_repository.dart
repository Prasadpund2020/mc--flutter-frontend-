import '../../../../core/services/pending_save.dart';

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/payment_models.dart';

/// Repository for `/api/v1/payments/*` endpoints.
class PaymentRepository {
  PaymentRepository(this._client, [this._saves]);
  final PendingSave? _saves;

  final ApiClient _client;

  Future<PaymentSummaryResponse> getSummary({
    int? customerId,
    String? search,
    String status = 'all',
    String customerStatus = 'all',
    String sort = 'name',
    int page = 1,
    int limit = 50,
  }) async {
    final res = await _client.get<PaymentSummaryResponse>(
      ApiEndpoints.paymentsSummary,
      queryParameters: {
        'customerId': ?customerId,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'status': status,
        'customerStatus': customerStatus,
        'sort': sort,
        'page': page,
        'limit': limit,
      },
      parser: (raw) =>
          PaymentSummaryResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<Uint8List> exportCsv() =>
      _client.downloadBytes(ApiEndpoints.paymentsExport);

  Future<CustomerPaymentHistoryResponse> getCustomerHistory(
    int customerId, {
    int? year,
    int? month,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await _client.get<CustomerPaymentHistoryResponse>(
      ApiEndpoints.customerPayments(customerId),
      queryParameters: {
        'year': ?year,
        'month': ?month,
        'page': page,
        'limit': limit,
      },
      parser: (raw) =>
          CustomerPaymentHistoryResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<PaymentReminderResult> remindCustomer(
    int customerId, {
    String? message,
  }) async {
    final res = await _client.post<PaymentReminderResult>(
      ApiEndpoints.remindCustomerPayment(customerId),
      data: {
        if (message != null && message.trim().isNotEmpty)
          'message': message.trim(),
      },
      parser: (raw) =>
          PaymentReminderResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<String> updateUpiId(String upiId) async {
    final res = await _client.put<Map<String, dynamic>>(
      ApiEndpoints.paymentsUpiId,
      data: {'upiId': upiId.trim()},
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
    return (res.data['upiId'] as String?) ?? upiId.trim();
  }

  Future<PaymentLinkResult> createPaymentLink({
    required int customerId,
    num? amount,
    String? upiId,
    String? note,
  }) async {
    final res = await _client.post<PaymentLinkResult>(
      ApiEndpoints.paymentLinks,
      data: {
        'customerId': customerId,
        'amount': ?amount,
        if (upiId != null && upiId.trim().isNotEmpty) 'upiId': upiId.trim(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      parser: (raw) => PaymentLinkResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<PaymentLinkResult> getPaymentLinkByCode(String code) async {
    final res = await _client.get<PaymentLinkResult>(
      ApiEndpoints.paymentLinkByCode(code),
      skipAuth: true,
      parser: (raw) => PaymentLinkResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<PaymentEntryItem> createPayment({
    required int customerId,
    required num amount,
    String? date,
    String? time,
    String paymentMode = 'cash',
    String paymentText = '',
    String collect = '',
    String? recipient,
  }) async {
    final queue = _saves;
    if (queue == null) throw StateError('Sign in before saving');
    final result = await queue.submit({
      'payment': {
        'customerId': customerId,
        'amount': amount,
        'date': ?date,
        'time': ?time,
        'paymentMode': paymentMode,
        'paymentText': paymentText,
        'collect': collect,
        'recipient': ?recipient,
      },
    });
    return PaymentEntryItem.fromJson(result['payment'] as Map<String, dynamic>);
  }

  Future<PaymentEntryItem> updatePayment(
    int paymentId, {
    num? amount,
    String? date,
    String? paymentMode,
    String? paymentText,
    String? collect,
  }) async {
    final res = await _client.patch<PaymentEntryItem>(
      ApiEndpoints.paymentById(paymentId),
      data: {
        'amount': ?amount,
        'date': ?date,
        'paymentMode': ?paymentMode,
        'paymentText': ?paymentText,
        'collect': ?collect,
      },
      parser: (raw) => PaymentEntryItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> deletePayment(int paymentId) async {
    await _client.delete<Map<String, dynamic>>(
      ApiEndpoints.paymentById(paymentId),
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }
}

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(
    ref.watch(apiClientProvider),
    ref.watch(pendingSaveProvider),
  );
});
