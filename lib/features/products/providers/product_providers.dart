import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/product_models.dart';
import '../data/repositories/product_repository.dart';

final productsListProvider = FutureProvider.autoDispose<ProductsListResult>((
  ref,
) {
  watchChanges(ref, const [Change.delivery, Change.product]);
  return ref.watch(productRepositoryProvider).listProducts();
});

final productUnitsProvider = FutureProvider.autoDispose<List<ProductUnit>>((
  ref,
) {
  watchChanges(ref, const []);
  return ref.watch(productRepositoryProvider).getUnits();
});

final productStockHistoryProvider = FutureProvider.autoDispose
    .family<ProductStockHistory, int>((ref, productId) {
      watchChanges(ref, const [Change.delivery, Change.product]);
      return ref.watch(productRepositoryProvider).getStockHistory(productId);
    });

class ProductController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  ProductRepository get _repo => ref.read(productRepositoryProvider);

  Future<bool> createProduct({
    required String name,
    required int unitId,
    required num rate,
    num? mrp,
    bool defaultProduct = false,
    required int initialStock,
  }) => _run(() async {
    await _repo.createProduct(
      name: name,
      unitId: unitId,
      rate: rate,
      mrp: mrp,
      defaultProduct: defaultProduct,
      initialStock: initialStock,
    );
    ref.invalidate(changeProvider(Change.product));
  });

  Future<bool> updateProduct(
    int productId, {
    String? name,
    int? unitId,
    num? rate,
    num? mrp,
    bool? defaultProduct,
  }) => _run(() async {
    await _repo.updateProduct(
      productId,
      name: name,
      unitId: unitId,
      rate: rate,
      mrp: mrp,
      defaultProduct: defaultProduct,
    );
    ref.invalidate(changeProvider(Change.product));
  });

  Future<bool> changeStatus({required int productId, required String status}) =>
      _run(() async {
        await _repo.updateProductStatus(productId: productId, status: status);
        ref.invalidate(changeProvider(Change.product));
      });

  Future<int?> assignToAllCustomers({
    required int productId,
    num deposit = 0,
    int dispenser = 0,
    int balance = 0,
  }) async {
    state = const AsyncLoading();
    try {
      final count = await _repo.assignToAllCustomers(
        productId: productId,
        deposit: deposit,
        dispenser: dispenser,
        balance: balance,
      );
      state = const AsyncData(null);
      ref.invalidate(changeProvider(Change.product));
      return count;
    } catch (err, st) {
      state = AsyncError(err, st);
      return null;
    }
  }

  Future<bool> addStock({
    required int productId,
    required int stock,
    String? stockDate,
  }) => _run(() async {
    await _repo.addStock(
      productId: productId,
      stock: stock,
      stockDate: stockDate,
    );
    ref.invalidate(changeProvider(Change.product));
  });

  Future<bool> updateStockEntry({
    required int productId,
    required int stockId,
    required int stock,
    String? stockDate,
  }) => _run(() async {
    await _repo.updateStockEntry(
      productId: productId,
      stockId: stockId,
      stock: stock,
      stockDate: stockDate,
    );
    ref.invalidate(changeProvider(Change.product));
  });

  Future<bool> deleteStockEntry({
    required int productId,
    required int stockId,
  }) => _run(() async {
    await _repo.deleteStockEntry(productId: productId, stockId: stockId);
    ref.invalidate(changeProvider(Change.product));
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

final productControllerProvider =
    NotifierProvider<ProductController, AsyncValue<void>>(
      ProductController.new,
    );
