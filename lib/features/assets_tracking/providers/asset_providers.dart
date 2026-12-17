import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/asset_models.dart';
import '../data/repositories/asset_repository.dart';

final depositsListProvider = FutureProvider.autoDispose
    .family<CustomerAssetsResponse, String>((ref, search) {
      watchChanges(ref, const [Change.customer, Change.asset, Change.product]);
      return ref.watch(assetRepositoryProvider).listDeposits(search: search);
    });

final dispensersListProvider = FutureProvider.autoDispose
    .family<CustomerAssetsResponse, String>((ref, search) {
      watchChanges(ref, const [Change.customer, Change.asset, Change.product]);
      return ref.watch(assetRepositoryProvider).listDispensers(search: search);
    });

class AssetController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  AssetRepository get _repo => ref.read(assetRepositoryProvider);

  Future<bool> updateDeposit(int id, num amount) => _run(() async {
    await _repo.updateDeposit(id, deposit: amount);
    ref.invalidate(changeProvider(Change.asset));
  });

  Future<bool> returnDeposit(int id) => _run(() async {
    await _repo.returnDeposit(id);
    ref.invalidate(changeProvider(Change.asset));
  });

  Future<bool> updateDispenser(int id, int count) => _run(() async {
    await _repo.updateDispenser(id, dispenser: count);
    ref.invalidate(changeProvider(Change.asset));
  });

  Future<bool> collectDispenser(int id) => _run(() async {
    await _repo.collectDispenser(id);
    ref.invalidate(changeProvider(Change.asset));
  });

  Future<bool> _run(Future<void> Function() task) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(task);
    return !state.hasError;
  }
}

final assetControllerProvider =
    NotifierProvider<AssetController, AsyncValue<void>>(AssetController.new);
