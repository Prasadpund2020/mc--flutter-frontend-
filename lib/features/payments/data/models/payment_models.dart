/// Data models for `/api/v1/payments/*` endpoints.
double _pDouble(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim()) ?? fallback;
  return fallback;
}

int _pInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? fallback;
  return fallback;
}

class CustomerLedgerRow {
  const CustomerLedgerRow({
    required this.customerId,
    required this.name,
    this.customerStatus = 'active',
    this.contact,
    this.totalPurchase = 0,
    this.totalPaid = 0,
    this.netBalance = 0,
    this.balanceStatus = 'settled',
    this.pendingAmount = 0,
    this.advanceAmount = 0,
    this.lastOrderDate,
    this.lastPaymentDate,
    this.lastPaymentAmount = 0,
  });

  final int customerId;
  final String name;
  final String customerStatus;
  bool get isActive => customerStatus == 'active';
  bool get canCollect => isActive || (customerStatus == 'suspended' && pendingAmount > 0);
  String get displayName => switch (customerStatus) {
    'suspended' => '$name (Suspended)',
    'archived' => '$name (Removed)',
    _ => name,
  };
  final String? contact;
  final double totalPurchase;
  final double totalPaid;
  final double netBalance;
  final String balanceStatus; // 'due' | 'advance' | 'settled'
  final double pendingAmount;
  final double advanceAmount;
  final String? lastOrderDate;
  final String? lastPaymentDate;
  final double lastPaymentAmount;

  bool get isDue => balanceStatus == 'due' || pendingAmount > 0;
  bool get isAdvance => balanceStatus == 'advance' || advanceAmount > 0;

  factory CustomerLedgerRow.fromJson(Map<String, dynamic> json) {
    return CustomerLedgerRow(
      customerId: _pInt(json['customerId']),
      customerStatus: json['customerStatus'] as String? ?? 'active',
      name: (json['name'] as String?) ?? '',
      contact: json['contact'] as String?,
      totalPurchase: _pDouble(json['totalPurchase']),
      totalPaid: _pDouble(json['totalPaid']),
      netBalance: _pDouble(json['netBalance']),
      balanceStatus: (json['balanceStatus'] as String?) ?? 'settled',
      pendingAmount: _pDouble(json['pendingAmount']),
      advanceAmount: _pDouble(json['advanceAmount']),
      lastOrderDate: json['lastOrderDate'] as String?,
      lastPaymentDate: json['lastPaymentDate'] as String?,
      lastPaymentAmount: _pDouble(json['lastPaymentAmount']),
    );
  }
}

class PaymentSummaryTotals {
  const PaymentSummaryTotals({
    this.totalPurchase = 0,
    this.totalPaid = 0,
    this.totalDueAmount = 0,
    this.totalAdvanceAmount = 0,
    this.netReceivable = 0,
  });

  final double totalPurchase;
  final double totalPaid;
  final double totalDueAmount;
  final double totalAdvanceAmount;
  final double netReceivable;

  factory PaymentSummaryTotals.fromJson(Map<String, dynamic> json) {
    return PaymentSummaryTotals(
      totalPurchase: _pDouble(json['totalPurchase']),
      totalPaid: _pDouble(json['totalPaid']),
      totalDueAmount: _pDouble(json['totalDueAmount']),
      totalAdvanceAmount: _pDouble(json['totalAdvanceAmount']),
      netReceivable: _pDouble(json['netReceivable']),
    );
  }
}

class PaymentSummaryResponse {
  const PaymentSummaryResponse({
    required this.items,
    required this.totals,
    this.upiId,
    this.total = 0,
    this.page = 1,
    this.limit = 50,
  });

  final List<CustomerLedgerRow> items;
  final PaymentSummaryTotals totals;
  final String? upiId;
  final int total;
  final int page;
  final int limit;

  factory PaymentSummaryResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final totalsJson =
        json['totals'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final pagination =
        json['pagination'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return PaymentSummaryResponse(
      items: rawItems
          .map((e) => CustomerLedgerRow.fromJson(e as Map<String, dynamic>))
          .toList(),
      totals: PaymentSummaryTotals.fromJson(totalsJson),
      upiId: json['upiId'] as String?,
      total: _pInt(pagination['total'], rawItems.length),
      page: _pInt(pagination['page'], 1),
      limit: _pInt(pagination['limit'], 50),
    );
  }
}

class PaymentEntryItem {
  const PaymentEntryItem({
    required this.paymentId,
    required this.customerId,
    this.vendorId = 0,
    this.driverId = 0,
    required this.amount,
    required this.date,
    this.time = '',
    this.paymentMode = 'cash',
    this.paymentText = '',
    this.collect = '',
    this.awaitingVendor = false,
    this.canEdit = false,
    this.canDelete = false,
  });

  final int paymentId;
  final int customerId;
  final int vendorId;
  final int driverId;
  final double amount;
  final String date;
  final String time;
  final String paymentMode;
  final String paymentText;
  final String collect;
  final bool awaitingVendor;
  final bool canEdit;
  final bool canDelete;

  factory PaymentEntryItem.fromJson(Map<String, dynamic> json) {
    return PaymentEntryItem(
      paymentId: _pInt(json['paymentId']),
      customerId: _pInt(json['customerId']),
      vendorId: _pInt(json['vendorId']),
      driverId: _pInt(json['driverId']),
      amount: _pDouble(json['amount']),
      date: (json['date'] as String?) ?? '',
      time: (json['time'] as String?) ?? '',
      paymentMode: (json['paymentMode'] as String?) ?? 'cash',
      paymentText: (json['paymentText'] as String?) ?? '',
      awaitingVendor: json['status'] == 'pending' && json['requestId'] != null,
      collect: (json['collect'] as String?) ?? '',
      canEdit: json['canEdit'] == true,
      canDelete: json['canDelete'] == true,
    );
  }
}

class MonthlyPaymentLedger {
  const MonthlyPaymentLedger({
    required this.year,
    required this.month,
    this.openingBalance = 0,
    this.monthPurchase = 0,
    this.monthPaid = 0,
    this.closingBalance = 0,
  });

  final int year;
  final int month;
  final double openingBalance;
  final double monthPurchase;
  final double monthPaid;
  final double closingBalance;

  factory MonthlyPaymentLedger.fromJson(Map<String, dynamic> json) {
    return MonthlyPaymentLedger(
      year: _pInt(json['year'], DateTime.now().year),
      month: _pInt(json['month'], DateTime.now().month),
      openingBalance: _pDouble(json['openingBalance']),
      monthPurchase: _pDouble(json['monthPurchase']),
      monthPaid: _pDouble(json['monthPaid']),
      closingBalance: _pDouble(json['closingBalance']),
    );
  }
}

class CustomerPaymentHistoryResponse {
  const CustomerPaymentHistoryResponse({
    required this.customerId,
    required this.customerName,
    this.customerContact,
    required this.monthlyLedger,
    required this.overallSummary,
    required this.items,
    this.total = 0,
  });

  final int customerId;
  final String customerName;
  final String? customerContact;
  final MonthlyPaymentLedger monthlyLedger;
  final CustomerLedgerRow overallSummary;
  final List<PaymentEntryItem> items;
  final int total;

  factory CustomerPaymentHistoryResponse.fromJson(Map<String, dynamic> json) {
    final cust =
        json['customer'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final ledger =
        json['monthlyLedger'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final overall =
        json['overallSummary'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final pagination =
        json['pagination'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return CustomerPaymentHistoryResponse(
      customerId: _pInt(cust['customerId']),
      customerName: (cust['name'] as String?) ?? '',
      customerContact: cust['contact'] as String?,
      monthlyLedger: MonthlyPaymentLedger.fromJson(ledger),
      overallSummary: CustomerLedgerRow.fromJson({
        ...overall,
        'customerId': _pInt(cust['customerId']),
        'name': (cust['name'] as String?) ?? '',
        'contact': cust['contact'],
      }),
      items: rawItems
          .map((e) => PaymentEntryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: _pInt(pagination['total'], rawItems.length),
    );
  }
}

class PaymentLinkResult {
  const PaymentLinkResult({
    this.id = 0,
    required this.code,
    this.vendorId = 0,
    this.customerId = 0,
    this.upiId = '',
    this.amount,
    required this.upiUri,
    this.vendorName,
    this.customerName,
  });

  final int id;
  final String code;
  final int vendorId;
  final int customerId;
  final String upiId;
  final double? amount;
  final String upiUri;
  final String? vendorName;
  final String? customerName;

  factory PaymentLinkResult.fromJson(Map<String, dynamic> json) {
    return PaymentLinkResult(
      id: _pInt(json['id']),
      code: (json['code'] as String?) ?? '',
      vendorId: _pInt(json['vendorId']),
      customerId: _pInt(json['customerId']),
      upiId: (json['upiId'] as String?) ?? '',
      amount: json['amount'] != null ? _pDouble(json['amount']) : null,
      upiUri: (json['upiUri'] as String?) ?? '',
      vendorName: json['vendorName'] as String?,
      customerName: json['customerName'] as String?,
    );
  }
}

class PaymentReminderResult {
  const PaymentReminderResult({
    required this.customerId,
    required this.customerName,
    required this.pendingAmount,
    required this.message,
  });

  final int customerId;
  final String customerName;
  final double pendingAmount;
  final String message;

  factory PaymentReminderResult.fromJson(Map<String, dynamic> json) {
    return PaymentReminderResult(
      customerId: _pInt(json['customerId']),
      customerName: (json['customerName'] as String?) ?? '',
      pendingAmount: _pDouble(json['pendingAmount']),
      message: (json['message'] as String?) ?? '',
    );
  }
}
