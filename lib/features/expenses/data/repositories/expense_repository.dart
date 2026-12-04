import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/expense_models.dart';

/// Repository for `/api/v1/expenses/*` endpoints.
class ExpenseRepository {
  ExpenseRepository(this._client);

  final ApiClient _client;

  Future<ExpensesListResponse> listExpenses({
    String? fromDate,
    String? toDate,
    String? type,
    String? employeeName,
    String? search,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await _client.get<ExpensesListResponse>(
      ApiEndpoints.expenses,
      queryParameters: {
        'fromDate': ?fromDate,
        'toDate': ?toDate,
        'type': ?type,
        'employeeName': ?employeeName,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'page': page,
        'limit': limit,
      },
      parser: (raw) =>
          ExpensesListResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<ExpenseSuggestions> getSuggestions() async {
    final res = await _client.get<ExpenseSuggestions>(
      ApiEndpoints.expenseSuggestions,
      parser: (raw) => ExpenseSuggestions.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<ExpenseItem> createExpense({
    required String type,
    String employeeName = '',
    required num amount,
    String? expenseDate,
  }) async {
    final res = await _client.post<ExpenseItem>(
      ApiEndpoints.expenses,
      data: {
        'type': type.trim(),
        'employeeName': employeeName.trim(),
        'amount': amount,
        'expenseDate': ?expenseDate,
      },
      parser: (raw) => ExpenseItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<ExpenseItem> updateExpense(
    int id, {
    String? type,
    String? employeeName,
    num? amount,
    String? expenseDate,
  }) async {
    final res = await _client.patch<ExpenseItem>(
      ApiEndpoints.expenseById(id),
      data: {
        if (type != null) 'type': type.trim(),
        if (employeeName != null) 'employeeName': employeeName.trim(),
        'amount': ?amount,
        'expenseDate': ?expenseDate,
      },
      parser: (raw) => ExpenseItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> deleteExpense(int id) async {
    await _client.delete<Map<String, dynamic>>(
      ApiEndpoints.expenseById(id),
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }
}

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository(ref.watch(apiClientProvider));
});
