import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/billing_models.dart';
import '../data/repositories/billing_repository.dart';

final invoicesListProvider = FutureProvider.autoDispose
    .family<List<InvoiceListItem>, int?>((ref, customerId) {
      watchChanges(ref, const []);
      return ref
          .watch(billingRepositoryProvider)
          .listInvoices(customerId: customerId);
    });

class StatementQuery {
  const StatementQuery({
    required this.customerId,
    required this.fromMonth,
    required this.toMonth,
  });

  final int customerId;
  final String fromMonth;
  final String toMonth;

  @override
  bool operator ==(Object other) =>
      other is StatementQuery &&
      other.customerId == customerId &&
      other.fromMonth == fromMonth &&
      other.toMonth == toMonth;

  @override
  int get hashCode => Object.hash(customerId, fromMonth, toMonth);
}

final customerStatementProvider = FutureProvider.autoDispose
    .family<CustomerStatementData, StatementQuery>((ref, query) {
      watchChanges(ref, const [
        Change.payment,
        Change.delivery,
        Change.customer,
      ]);
      return ref
          .watch(billingRepositoryProvider)
          .getCustomerStatement(
            customerId: query.customerId,
            fromMonth: query.fromMonth,
            toMonth: query.toMonth,
          );
    });

class BillingController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  BillingRepository get _repo => ref.read(billingRepositoryProvider);

  Future<InvoicePreviewData?> createInvoice({
    required int customerId,
    required String fromDate,
    String? toDate,
    bool includeGst = false,
    int? invoiceNo,
    String? invoiceDate,
    String? customerGst,
  }) async {
    state = const AsyncLoading();
    InvoicePreviewData? created;
    state = await AsyncValue.guard(() async {
      created = await _repo.createInvoice(
        customerId: customerId,
        fromDate: fromDate,
        toDate: toDate,
        includeGst: includeGst,
        invoiceNo: invoiceNo,
        invoiceDate: invoiceDate,
        customerGst: customerGst,
      );
      ref.invalidate(invoicesListProvider);
    });
    return state.hasError ? null : created;
  }
}

final billingControllerProvider =
    NotifierProvider<BillingController, AsyncValue<void>>(
      BillingController.new,
    );
