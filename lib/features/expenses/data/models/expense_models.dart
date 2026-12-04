/// Data models for `/api/v1/expenses/*` endpoints.
double _eDouble(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim()) ?? fallback;
  return fallback;
}

int _eInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? fallback;
  return fallback;
}

class ExpenseItem {
  const ExpenseItem({
    required this.id,
    this.vendorId = 0,
    required this.type,
    this.employeeName = '',
    required this.amount,
    required this.expenseDate,
    this.datetime = '',
  });

  final int id;
  final int vendorId;
  final String type;
  final String employeeName;
  final double amount;
  final String expenseDate;
  final String datetime;

  factory ExpenseItem.fromJson(Map<String, dynamic> json) {
    return ExpenseItem(
      id: _eInt(json['id']),
      vendorId: _eInt(json['vendorId']),
      type: (json['type'] as String?) ?? '',
      employeeName: (json['employeeName'] as String?) ?? '',
      amount: _eDouble(json['amount']),
      expenseDate: (json['expenseDate'] as String?) ?? '',
      datetime: (json['datetime'] as String?) ?? '',
    );
  }
}

class ExpensesListResponse {
  const ExpensesListResponse({
    required this.items,
    this.totalAmount = 0,
    this.total = 0,
  });

  final List<ExpenseItem> items;
  final double totalAmount;
  final int total;

  factory ExpensesListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final summary =
        json['summary'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final pagination =
        json['pagination'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return ExpensesListResponse(
      items: rawItems
          .map((e) => ExpenseItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalAmount: _eDouble(summary['totalAmount']),
      total: _eInt(pagination['total'], rawItems.length),
    );
  }
}

class ExpenseSuggestions {
  const ExpenseSuggestions({
    this.types = const [],
    this.employeeNames = const [],
  });

  final List<String> types;
  final List<String> employeeNames;

  factory ExpenseSuggestions.fromJson(Map<String, dynamic> json) {
    return ExpenseSuggestions(
      types: (json['types'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
      employeeNames: (json['employeeNames'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
    );
  }
}
