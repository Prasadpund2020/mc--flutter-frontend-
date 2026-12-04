import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/driver_models.dart';
import '../data/repositories/driver_repository.dart';

final driversListProvider = FutureProvider<List<DriverItem>>((ref) {
  return ref.watch(driverRepositoryProvider).listDrivers();
});

final driverCollectionsProvider = FutureProvider.family<
    ({List<DriverCollectionBucket> drivers, num grandTotal}), int>(
  (ref, driverId) =>
      ref.watch(driverRepositoryProvider).getCollections(driverId),
);

final driverPayoutLedgerProvider =
    FutureProvider.family<DriverPayoutLedger, int>((ref, driverId) {
  return ref.watch(driverRepositoryProvider).listPayouts(driverId);
});

class DriverController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  DriverRepository get _repo => ref.read(driverRepositoryProvider);

  Future<DriverItem?> createDriver({
    required String name,
    required String contact,
    String? email,
    String? address,
    String? password,
  }) async {
    state = const AsyncLoading();
    try {
      final created = await _repo.createDriver(
        name: name,
        contact: contact,
        email: email,
        address: address,
        password: password,
      );
      ref.invalidate(driversListProvider);
      state = const AsyncData(null);
      return created;
    } catch (err, st) {
      state = AsyncError(err, st);
      return null;
    }
  }

  Future<bool> updateDriver(
    int id, {
    String? name,
    String? contact,
    String? email,
    String? address,
  }) =>
      _run(() async {
        await _repo.updateDriver(
          id,
          name: name,
          contact: contact,
          email: email,
          address: address,
        );
        ref.invalidate(driversListProvider);
      });

  Future<bool> toggleStatus({
    required int driverId,
    required String status,
  }) =>
      _run(() async {
        await _repo.updateStatus(driverId: driverId, status: status);
        ref.invalidate(driversListProvider);
      });

  Future<bool> markCollected({
    required int driverId,
    required List<int> paymentIds,
  }) =>
      _run(() async {
        await _repo.markCollectionsCollected(paymentIds);
        ref.invalidate(driversListProvider);
        ref.invalidate(driverCollectionsProvider(driverId));
      });

  Future<bool> addPayout({
    required int driverId,
    required int amount,
    String? date,
    String paymentMode = 'Cash',
    String? paymentText,
  }) =>
      _run(() async {
        await _repo.createPayout(
          driverId: driverId,
          amount: amount,
          date: date,
          paymentMode: paymentMode,
          paymentText: paymentText,
        );
        ref.invalidate(driverPayoutLedgerProvider(driverId));
      });

  Future<bool> deletePayout({
    required int driverId,
    required int payoutId,
  }) =>
      _run(() async {
        await _repo.deletePayout(driverId: driverId, payoutId: payoutId);
        ref.invalidate(driverPayoutLedgerProvider(driverId));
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

final driverControllerProvider =
    NotifierProvider<DriverController, AsyncValue<void>>(
  DriverController.new,
);
