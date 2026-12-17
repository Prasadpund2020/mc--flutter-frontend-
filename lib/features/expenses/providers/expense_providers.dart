import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/expense_models.dart';
import '../data/repositories/expense_repository.dart';

class ExpenseFilter {
  const ExpenseFilter({
    this.search = '',
    this.type,
    this.fromDate,
    this.toDate,
  });

  final String search;
  final String? type;
  final String? fromDate;
  final String? toDate;

  @override
  bool operator ==(Object other) =>
      other is ExpenseFilter &&
      other.search == search &&
      other.type == type &&
      other.fromDate == fromDate &&
      other.toDate == toDate;

  @override
  int get hashCode => Object.hash(search, type, fromDate, toDate);
}

final expensesListProvider = FutureProvider.autoDispose
    .family<ExpensesListResponse, ExpenseFilter>((ref, filter) {
      watchChanges(ref, const [Change.expense]);
      return ref
          .watch(expenseRepositoryProvider)
          .listExpenses(
            search: filter.search,
            type: filter.type,
            fromDate: filter.fromDate,
            toDate: filter.toDate,
          );
    });

final expenseSuggestionsProvider =
    FutureProvider.autoDispose<ExpenseSuggestions>((ref) {
      watchChanges(ref, const [Change.expense]);
      return ref.watch(expenseRepositoryProvider).getSuggestions();
    });

class ExpenseController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  ExpenseRepository get _repo => ref.read(expenseRepositoryProvider);

  Future<ExpenseItem?> createExpense({
    required String type,
    String employeeName = '',
    required num amount,
    String? expenseDate,
  }) async {
    state = const AsyncLoading();
    ExpenseItem? item;
    state = await AsyncValue.guard(() async {
      item = await _repo.createExpense(
        type: type,
        employeeName: employeeName,
        amount: amount,
        expenseDate: expenseDate,
      );
      _invalidate();
    });
    return state.hasError ? null : item;
  }

  Future<ExpenseItem?> updateExpense(
    int id, {
    String? type,
    String? employeeName,
    num? amount,
    String? expenseDate,
  }) async {
    state = const AsyncLoading();
    ExpenseItem? item;
    state = await AsyncValue.guard(() async {
      item = await _repo.updateExpense(
        id,
        type: type,
        employeeName: employeeName,
        amount: amount,
        expenseDate: expenseDate,
      );
      _invalidate();
    });
    return state.hasError ? null : item;
  }

  Future<bool> deleteExpense(int id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repo.deleteExpense(id);
      _invalidate();
    });
    return !state.hasError;
  }

  void _invalidate() {
    ref.invalidate(changeProvider(Change.expense));
  }
}

final expenseControllerProvider =
    NotifierProvider<ExpenseController, AsyncValue<void>>(
      ExpenseController.new,
    );
