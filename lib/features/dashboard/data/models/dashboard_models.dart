/// Data models for `/api/v1/dashboard/*` endpoints.
double _dDouble(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim()) ?? fallback;
  return fallback;
}

int _dInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? fallback;
  return fallback;
}

class VendorDashboard {
  const VendorDashboard({
    this.currency = 'INR',
    required this.fromDate,
    required this.toDate,
    this.totalCurrentStock = 0,
    this.stockPurchaseValue = 0,
    this.stockSaleValue = 0,
    this.estimatedStockProfit = 0,
    this.totalActiveCustomers = 0,
    this.newCustomersInRange = 0,
    this.periodSoldQty = 0,
    this.periodSaleAmount = 0,
    this.periodProfit = 0,
    this.periodPaymentReceived = 0,
    this.periodPendingAmount = 0,
    this.overallPendingAmount = 0,
    this.periodExpenseAmount = 0,
    this.todayPendingOrders = 0,
    this.earliestCardDate,
  });

  final String currency;
  final String fromDate;
  final String toDate;
  final int totalCurrentStock;
  final double stockPurchaseValue;
  final double stockSaleValue;
  final double estimatedStockProfit;
  final int totalActiveCustomers;
  final int newCustomersInRange;
  final double periodSoldQty;
  final double periodSaleAmount;
  final double periodProfit;
  final double periodPaymentReceived;
  final double periodPendingAmount;
  final double overallPendingAmount;
  final double periodExpenseAmount;
  final int todayPendingOrders;
  final String? earliestCardDate;

  factory VendorDashboard.fromJson(Map<String, dynamic> json) {
    final range =
        json['range'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final stock =
        json['stock'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final customers =
        json['customers'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final sales =
        json['sales'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final ops =
        json['operations'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return VendorDashboard(
      currency: (json['currency'] as String?) ?? 'INR',
      fromDate: (range['fromDate'] as String?) ?? '',
      toDate: (range['toDate'] as String?) ?? '',
      totalCurrentStock: _dInt(stock['totalCurrentStock']),
      stockPurchaseValue: _dDouble(stock['stockPurchaseValue']),
      stockSaleValue: _dDouble(stock['stockSaleValue']),
      estimatedStockProfit: _dDouble(stock['estimatedStockProfit']),
      totalActiveCustomers: _dInt(customers['totalActiveCustomers']),
      newCustomersInRange: _dInt(customers['newCustomersInRange']),
      periodSoldQty: _dDouble(sales['periodSoldQty']),
      periodSaleAmount: _dDouble(sales['periodSaleAmount']),
      periodProfit: _dDouble(sales['periodProfit']),
      periodPaymentReceived: _dDouble(sales['periodPaymentReceived']),
      periodPendingAmount: _dDouble(sales['periodPendingAmount']),
      overallPendingAmount: _dDouble(sales['overallPendingAmount']),
      periodExpenseAmount: _dDouble(ops['periodExpenseAmount']),
      todayPendingOrders: _dInt(ops['todayPendingOrders']),
      earliestCardDate: ops['earliestCardDate'] as String?,
    );
  }
}

class CustomerDashboard {
  const CustomerDashboard({
    required this.customerId,
    required this.name,
    required this.today,
    this.totalPurchase = 0,
    this.totalPaid = 0,
    this.pendingAmount = 0,
    this.advanceAmount = 0,
    this.bottleBalance = 0,
    this.totalDeposit = 0,
    this.totalDispenser = 0,
    this.todayDeliveredQty = 0,
    this.upcomingPendingOrders = 0,
  });

  final int customerId;
  final String name;
  final String today;
  final double totalPurchase;
  final double totalPaid;
  final double pendingAmount;
  final double advanceAmount;
  final int bottleBalance;
  final double totalDeposit;
  final int totalDispenser;
  final double todayDeliveredQty;
  final int upcomingPendingOrders;

  factory CustomerDashboard.fromJson(Map<String, dynamic> json) {
    final fin = json['financials'] as Map<String, dynamic>? ??
        const <String, dynamic>{};
    final bottles =
        json['bottles'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final activity = json['todayActivity'] as Map<String, dynamic>? ??
        const <String, dynamic>{};

    return CustomerDashboard(
      customerId: _dInt(json['customerId']),
      name: (json['name'] as String?) ?? '',
      today: (json['today'] as String?) ?? '',
      totalPurchase: _dDouble(fin['totalPurchase']),
      totalPaid: _dDouble(fin['totalPaid']),
      pendingAmount: _dDouble(fin['pendingAmount']),
      advanceAmount: _dDouble(fin['advanceAmount']),
      bottleBalance: _dInt(bottles['bottleBalance']),
      totalDeposit: _dDouble(bottles['totalDeposit']),
      totalDispenser: _dInt(bottles['totalDispenser']),
      todayDeliveredQty: _dDouble(activity['todayDeliveredQty']),
      upcomingPendingOrders: _dInt(activity['upcomingPendingOrders']),
    );
  }
}
