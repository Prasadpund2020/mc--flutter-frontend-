import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../customers/providers/customer_providers.dart';
import '../data/models/payment_models.dart';
import '../data/repositories/payment_repository.dart';

class PaymentSummaryFilter {
  const PaymentSummaryFilter({
    this.status = 'all',
    this.search = '',
    this.customerId,
  });

  final String status; // 'all' | 'due' | 'advance' | 'settled'
  final String search;
  final int? customerId;

  @override
  bool operator ==(Object other) =>
      other is PaymentSummaryFilter &&
      other.status == status &&
      other.search == search &&
      other.customerId == customerId;

  @override
  int get hashCode => Object.hash(status, search, customerId);
}

class CustomerPaymentQuery {
  const CustomerPaymentQuery({
    required this.customerId,
    this.year,
    this.month,
  });

  final int customerId;
  final int? year;
  final int? month;

  @override
  bool operator ==(Object other) =>
      other is CustomerPaymentQuery &&
      other.customerId == customerId &&
      other.year == year &&
      other.month == month;

  @override
  int get hashCode => Object.hash(customerId, year, month);
}

final paymentSummaryProvider =
    FutureProvider.family<PaymentSummaryResponse, PaymentSummaryFilter>(
        (ref, filter) {
  return ref.watch(paymentRepositoryProvider).getSummary(
        status: filter.status,
        search: filter.search,
        customerId: filter.customerId,
      );
});

final customerPaymentHistoryProvider = FutureProvider.family<
    CustomerPaymentHistoryResponse, CustomerPaymentQuery>((ref, query) {
  return ref.watch(paymentRepositoryProvider).getCustomerHistory(
        query.customerId,
        year: query.year,
        month: query.month,
      );
});

class PaymentController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  PaymentRepository get _repo => ref.read(paymentRepositoryProvider);

  Future<PaymentEntryItem?> recordPayment({
    required int customerId,
    required num amount,
    String? date,
    String paymentMode = 'cash',
    String paymentText = '',
    String collect = '',
  }) async {
    state = const AsyncLoading();
    PaymentEntryItem? created;
    state = await AsyncValue.guard(() async {
      created = await _repo.createPayment(
        customerId: customerId,
        amount: amount,
        date: date,
        paymentMode: paymentMode,
        paymentText: paymentText,
        collect: collect,
      );
      _invalidate(customerId);
    });
    return state.hasError ? null : created;
  }

  Future<PaymentEntryItem?> updatePayment(
    int paymentId, {
    required int customerId,
    num? amount,
    String? date,
    String? paymentMode,
    String? paymentText,
    String? collect,
  }) async {
    state = const AsyncLoading();
    PaymentEntryItem? updated;
    state = await AsyncValue.guard(() async {
      updated = await _repo.updatePayment(
        paymentId,
        amount: amount,
        date: date,
        paymentMode: paymentMode,
        paymentText: paymentText,
        collect: collect,
      );
      _invalidate(customerId);
    });
    return state.hasError ? null : updated;
  }

  Future<bool> deletePayment({
    required int paymentId,
    required int customerId,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repo.deletePayment(paymentId);
      _invalidate(customerId);
    });
    return !state.hasError;
  }

  Future<String?> saveVendorUpiId(String upiId) async {
    state = const AsyncLoading();
    String? saved;
    state = await AsyncValue.guard(() async {
      saved = await _repo.updateUpiId(upiId);
      ref.invalidate(paymentSummaryProvider);
    });
    return state.hasError ? null : saved;
  }

  Future<PaymentLinkResult?> createPaymentLink({
    required int customerId,
    num? amount,
    String? upiId,
    String? note,
  }) async {
    state = const AsyncLoading();
    PaymentLinkResult? link;
    state = await AsyncValue.guard(() async {
      link = await _repo.createPaymentLink(
        customerId: customerId,
        amount: amount,
        upiId: upiId,
        note: note,
      );
      ref.invalidate(paymentSummaryProvider);
    });
    return state.hasError ? null : link;
  }

  Future<PaymentReminderResult?> remindCustomer(
    int customerId, {
    String? message,
  }) async {
    state = const AsyncLoading();
    PaymentReminderResult? result;
    state = await AsyncValue.guard(() async {
      result = await _repo.remindCustomer(customerId, message: message);
    });
    return state.hasError ? null : result;
  }

  void _invalidate(int customerId) {
    ref.invalidate(paymentSummaryProvider);
    ref.invalidate(customerPaymentHistoryProvider);
    ref.invalidate(customerDetailProvider(customerId));
  }
}

final paymentControllerProvider =
    NotifierProvider<PaymentController, AsyncValue<void>>(
  PaymentController.new,
);
