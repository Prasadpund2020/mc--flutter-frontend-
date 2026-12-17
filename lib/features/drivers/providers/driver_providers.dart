import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/driver_models.dart';
import '../data/repositories/driver_repository.dart';

final driversListProvider = FutureProvider.autoDispose<List<DriverItem>>((ref) {
  watchChanges(ref, const [Change.driver, Change.payment, Change.delivery]);
  return ref.watch(driverRepositoryProvider).listDrivers();
});

final driverCollectionsProvider = FutureProvider.autoDispose
    .family<({List<DriverCollectionBucket> drivers, num grandTotal}), int>((
      ref,
      driverId,
    ) {
      watchChanges(ref, const [
        Change.payment,
        Change.delivery,
        Change.customer,
        Change.driver,
      ]);
      return ref.watch(driverRepositoryProvider).getCollections(driverId);
    });

final driverPayoutLedgerProvider = FutureProvider.autoDispose
    .family<DriverPayoutLedger, int>((ref, driverId) {
      watchChanges(ref, const []);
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
      ref.invalidate(changeProvider(Change.driver));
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
  }) => _run(() async {
    await _repo.updateDriver(
      id,
      name: name,
      contact: contact,
      email: email,
      address: address,
    );
    ref.invalidate(changeProvider(Change.driver));
  });

  Future<bool> toggleStatus({required int driverId, required String status}) =>
      _run(() async {
        await _repo.updateStatus(driverId: driverId, status: status);
        ref.invalidate(changeProvider(Change.driver));
      });

  Future<bool> markCollected({
    required int driverId,
    required List<int> paymentIds,
  }) => _run(() async {
    await _repo.markCollectionsCollected(paymentIds);
    ref.invalidate(changeProvider(Change.driver));
  });

  Future<bool> addPayout({
    required int driverId,
    required int amount,
    String? date,
    String paymentMode = 'Cash',
    String? paymentText,
  }) => _run(() async {
    await _repo.createPayout(
      driverId: driverId,
      amount: amount,
      date: date,
      paymentMode: paymentMode,
      paymentText: paymentText,
    );
    ref.invalidate(driverPayoutLedgerProvider(driverId));
  });

  Future<bool> deletePayout({required int driverId, required int payoutId}) =>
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
    NotifierProvider<DriverController, AsyncValue<void>>(DriverController.new);
