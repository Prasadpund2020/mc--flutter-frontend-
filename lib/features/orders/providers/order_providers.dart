import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/order_models.dart';
import '../data/repositories/order_repository.dart';

class OrderFilter {
  const OrderFilter({this.mode = 'upcoming', this.status, this.customerId});

  final String mode; // 'upcoming' | 'past' | 'all'
  final String? status; // 'pending' | 'completed' | 'delete'
  final int? customerId;

  @override
  bool operator ==(Object other) =>
      other is OrderFilter &&
      other.mode == mode &&
      other.status == status &&
      other.customerId == customerId;

  @override
  int get hashCode => Object.hash(mode, status, customerId);
}

final ordersListProvider = FutureProvider.autoDispose
    .family<OrdersListResponse, OrderFilter>((ref, filter) {
      watchChanges(ref, const [
        Change.delivery,
        Change.order,
        Change.product,
        Change.customer,
      ]);
      return ref
          .watch(orderRepositoryProvider)
          .listOrders(
            mode: filter.mode,
            status: filter.status,
            customerId: filter.customerId,
          );
    });

class OrderController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  OrderRepository get _repo => ref.read(orderRepositoryProvider);

  Future<OrderItem?> createOrder({
    int? customerId,
    required int productId,
    required String date,
    required num qty,
    String? address,
    String? deliveryTime,
    num? expectedGst,
    num? expectedRate,
    String? orderType,
  }) async {
    state = const AsyncLoading();
    OrderItem? created;
    state = await AsyncValue.guard(() async {
      created = await _repo.createOrder(
        customerId: customerId,
        productId: productId,
        date: date,
        qty: qty,
        address: address,
        deliveryTime: deliveryTime,
        expectedGst: expectedGst,
        expectedRate: expectedRate,
        orderType: orderType,
      );
      _invalidate();
    });
    return state.hasError ? null : created;
  }

  Future<OrderItem?> updateOrder(
    int orderId, {
    String action = 'edit',
    int? productId,
    String? date,
    num? qty,
    String? address,
    String? deliveryTime,
    num? expectedGst,
    num? expectedRate,
    String? orderType,
  }) async {
    state = const AsyncLoading();
    OrderItem? updated;
    state = await AsyncValue.guard(() async {
      updated = await _repo.updateOrder(
        orderId,
        action: action,
        productId: productId,
        date: date,
        qty: qty,
        address: address,
        deliveryTime: deliveryTime,
        expectedGst: expectedGst,
        expectedRate: expectedRate,
        orderType: orderType,
      );
      _invalidate();
    });
    return state.hasError ? null : updated;
  }

  Future<OrderItem?> remindOrder(int orderId) async {
    state = const AsyncLoading();
    OrderItem? updated;
    state = await AsyncValue.guard(() async {
      updated = await _repo.remindOrder(orderId);
      _invalidate();
    });
    return state.hasError ? null : updated;
  }

  Future<bool> cancelOrDeleteOrder(
    int orderId, {
    bool hardDelete = false,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repo.cancelOrDeleteOrder(orderId, hardDelete: hardDelete);
      _invalidate();
    });
    return !state.hasError;
  }

  void _invalidate() {
    ref.invalidate(changeProvider(Change.order));
  }
}

final orderControllerProvider =
    NotifierProvider<OrderController, AsyncValue<void>>(OrderController.new);
