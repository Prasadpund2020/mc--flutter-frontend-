import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_response.dart';
import '../../assets_tracking/providers/asset_providers.dart';
import '../data/models/customer_models.dart';
import '../data/repositories/customer_repository.dart';

class CustomerFilter {
  const CustomerFilter({
    this.search = '',
    this.eventCustomer = 'no',
    this.status = 'active',
  });

  final String search;
  final String eventCustomer; // 'no' | 'yes' | 'all'
  final String status; // 'active' | 'suspend'

  @override
  bool operator ==(Object other) =>
      other is CustomerFilter &&
      other.search == search &&
      other.eventCustomer == eventCustomer &&
      other.status == status;

  @override
  int get hashCode => Object.hash(search, eventCustomer, status);
}

class CustomerPageQuery {
  const CustomerPageQuery({
    required this.filter,
    this.page = 1,
    this.perPage = 50,
  });

  final CustomerFilter filter;
  final int page;
  final int perPage;

  @override
  bool operator ==(Object other) =>
      other is CustomerPageQuery &&
      other.filter == filter &&
      other.page == page &&
      other.perPage == perPage;

  @override
  int get hashCode => Object.hash(filter, page, perPage);
}

final customersPageProvider = FutureProvider.family<
    ({List<CustomerItem> items, PaginationMeta? meta}),
    CustomerPageQuery>((ref, query) {
  return ref.watch(customerRepositoryProvider).listCustomers(
        page: query.page,
        perPage: query.perPage,
        search: query.filter.search,
        eventCustomer: query.filter.eventCustomer,
        status: query.filter.status,
      );
});

final customersListProvider =
    FutureProvider.family<List<CustomerItem>, CustomerFilter>(
        (ref, filter) async {
  final result = await ref.watch(customerRepositoryProvider).listCustomers(
        search: filter.search,
        eventCustomer: filter.eventCustomer,
        status: filter.status,
      );
  return result.items;
});

final allActiveCustomersProvider =
    FutureProvider<List<CustomerItem>>((ref) async {
  final repo = ref.watch(customerRepositoryProvider);
  final all = <CustomerItem>[];
  var page = 1;
  while (true) {
    final result = await repo.listCustomers(
      page: page,
      perPage: 200,
      eventCustomer: 'all',
      status: 'active',
    );
    all.addAll(result.items);
    final totalPages = result.meta?.totalPages ?? 1;
    if (page >= totalPages || result.items.isEmpty) break;
    page++;
  }
  return all;
});

final customerDetailProvider =
    FutureProvider.family<CustomerItem, int>((ref, customerId) {
  return ref.watch(customerRepositoryProvider).getCustomer(customerId);
});

final customerProductsProvider =
    FutureProvider.family<List<CustomerProductAssignment>, int>(
        (ref, customerId) {
  return ref.watch(customerRepositoryProvider).getCustomerProducts(customerId);
});

final customerQrProvider =
    FutureProvider.family<CustomerQrData, int>((ref, customerId) {
  return ref.watch(customerRepositoryProvider).getCustomerQr(customerId);
});

final inactiveCustomersProvider = FutureProvider.family<List<CustomerItem>,
    ({int days, String eventCustomer})>((ref, args) {
  return ref.watch(customerRepositoryProvider).listInactiveCustomers(
        days: args.days,
        eventCustomer: args.eventCustomer,
      );
});

class CustomerController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  CustomerRepository get _repo => ref.read(customerRepositoryProvider);

  Future<CustomerItem?> createCustomer({
    required String name,
    required String contact,
    int? contactCode,
    String? email,
    String? address,
    int? cityId,
    num? rate,
    int? dueAmount,
    int? balanceCan,
    int? dispenser,
    num? deposit,
    bool eventCustomer = false,
    String? gst,
    int? routeId,
    int? productId,
  }) async {
    state = const AsyncLoading();
    try {
      final created = await _repo.createCustomer(
        name: name,
        contact: contact,
        contactCode: contactCode,
        email: email,
        address: address,
        cityId: cityId,
        rate: rate,
        dueAmount: dueAmount,
        balanceCan: balanceCan,
        dispenser: dispenser,
        deposit: deposit,
        eventCustomer: eventCustomer,
        gst: gst,
        routeId: routeId,
        productId: productId,
      );
      ref.invalidate(customersListProvider);
      ref.invalidate(customersPageProvider);
      ref.invalidate(allActiveCustomersProvider);
      ref.invalidate(depositsListProvider);
      ref.invalidate(dispensersListProvider);
      state = const AsyncData(null);
      return created;
    } catch (err, st) {
      state = AsyncError(err, st);
      return null;
    }
  }

  Future<bool> updateCustomer(
    int customerId, {
    String? name,
    String? contact,
    int? contactCode,
    String? email,
    String? address,
    int? cityId,
    num? rate,
    int? dueAmount,
    int? balanceCan,
    int? dispenser,
    bool? eventCustomer,
    String? gst,
  }) =>
      _run(() async {
        await _repo.updateCustomer(
          customerId,
          name: name,
          contact: contact,
          contactCode: contactCode,
          email: email,
          address: address,
          cityId: cityId,
          rate: rate,
          dueAmount: dueAmount,
          balanceCan: balanceCan,
          dispenser: dispenser,
          eventCustomer: eventCustomer,
          gst: gst,
        );
        ref.invalidate(customersListProvider);
        ref.invalidate(customersPageProvider);
        ref.invalidate(customerDetailProvider(customerId));
        ref.invalidate(depositsListProvider);
        ref.invalidate(dispensersListProvider);
      });

  Future<bool> updateStatus({
    required int customerId,
    required String status,
  }) =>
      _run(() async {
        await _repo.updateStatus(customerId: customerId, status: status);
        ref.invalidate(customersListProvider);
        ref.invalidate(customersPageProvider);
        ref.invalidate(customerDetailProvider(customerId));
        ref.invalidate(depositsListProvider);
        ref.invalidate(dispensersListProvider);
      });

  Future<bool> assignProduct({
    required int customerId,
    required int productId,
    num? rate,
    num? deposit,
    int? dispenser,
    int? balance,
  }) =>
      _run(() async {
        await _repo.assignCustomerProduct(
          customerId: customerId,
          productId: productId,
          rate: rate,
          deposit: deposit,
          dispenser: dispenser,
          balance: balance,
        );
        ref.invalidate(customerProductsProvider(customerId));
        ref.invalidate(depositsListProvider);
        ref.invalidate(dispensersListProvider);
      });

  Future<bool> removeProduct({
    required int customerId,
    required int assignmentId,
  }) =>
      _run(() async {
        await _repo.removeCustomerProduct(
          customerId: customerId,
          assignmentId: assignmentId,
        );
        ref.invalidate(customerProductsProvider(customerId));
        ref.invalidate(depositsListProvider);
        ref.invalidate(dispensersListProvider);
      });

  Future<bool> moveCustomerPosition({
    required int customerId,
    required int position,
  }) =>
      _run(() async {
        await _repo.moveCustomerPosition(customerId, position: position);
        ref.invalidate(customersListProvider);
        ref.invalidate(customersPageProvider);
        ref.invalidate(allActiveCustomersProvider);
      });

  Future<bool> _run(Future<void> Function() task) async {
    state = const AsyncLoading();
    try {
      await task();
      state = const AsyncData(null);
      return true;
    } catch (err, st) {
      state = AsyncError(err, st);
      return false;
    }
  }
}

final customerControllerProvider =
    NotifierProvider<CustomerController, AsyncValue<void>>(
  CustomerController.new,
);
