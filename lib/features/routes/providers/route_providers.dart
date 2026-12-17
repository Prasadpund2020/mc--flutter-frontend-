import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/route_models.dart';
import '../data/repositories/route_repository.dart';

final routesListProvider = FutureProvider.autoDispose<List<RouteItem>>((ref) {
  watchChanges(ref, const [Change.customer]);
  return ref.watch(routeRepositoryProvider).listRoutes();
});

final routeDeliverySheetProvider = FutureProvider.autoDispose
    .family<RouteDeliverySheet, int>((ref, routeId) {
      watchChanges(ref, const [
        Change.delivery,
        Change.order,
        Change.product,
        Change.customer,
      ]);
      return ref.watch(routeRepositoryProvider).getDeliverySheet(routeId);
    });

class RouteController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  RouteRepository get _repo => ref.read(routeRepositoryProvider);

  Future<bool> createRoute({
    required String name,
    List<int> customerIds = const [],
  }) => _run(() async {
    await _repo.createRoute(name: name, customerIds: customerIds);
    ref.invalidate(routesListProvider);
  });

  Future<bool> updateRoute(
    int routeId, {
    String? name,
    List<int>? customerIds,
  }) => _run(() async {
    await _repo.updateRoute(routeId, name: name, customerIds: customerIds);
    ref.invalidate(routesListProvider);
    ref.invalidate(routeDeliverySheetProvider(routeId));
  });

  Future<bool> deleteRoute(int routeId) => _run(() async {
    await _repo.deleteRoute(routeId);
    ref.invalidate(routesListProvider);
  });

  Future<bool> removeCustomer({
    required int routeId,
    required int customerId,
  }) => _run(() async {
    await _repo.removeCustomerFromRoute(
      routeId: routeId,
      customerId: customerId,
    );
    ref.invalidate(routesListProvider);
    ref.invalidate(routeDeliverySheetProvider(routeId));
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

final routeControllerProvider =
    NotifierProvider<RouteController, AsyncValue<void>>(RouteController.new);
