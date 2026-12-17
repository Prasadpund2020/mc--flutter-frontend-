/// Data models for `/api/v1/cards/*` endpoints.
double _parseDouble(Object? value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

int _parseInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

bool _parseYesBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is String) {
    final lower = value.trim().toLowerCase();
    return lower == 'yes' || lower == 'true' || lower == '1';
  }
  return fallback;
}

class CardEntryItem {
  const CardEntryItem({
    required this.cardId,
    required this.customerId,
    this.customerName = '',
    this.customerContact = '',
    this.vendorId = 0,
    this.driverId = 0,
    required this.productId,
    required this.productName,
    required this.date,
    this.time = '',
    required this.purchaseCan,
    required this.emptyCan,
    required this.balanceCan,
    required this.rate,
    this.gstPercent = 0,
    required this.amount,
    this.returnable = true,
    this.deliveredBy,
    this.canEdit = false,
    this.isManualBalance = false,
    this.balanceNote,
    this.adjustedBy,
  });

  final int cardId;
  final int customerId;
  final String customerName;
  final String customerContact;
  final int vendorId;
  final int driverId;
  final int productId;
  final String productName;
  final String date;
  final String time;
  final double purchaseCan;
  final int emptyCan;
  final int balanceCan;
  final double rate;
  final double gstPercent;
  final double amount;
  final bool returnable;
  final String? deliveredBy;
  final bool canEdit;
  final bool isManualBalance;
  final String? balanceNote;
  final String? adjustedBy;

  factory CardEntryItem.fromJson(Map<String, dynamic> json) {
    final purchase = _parseDouble(json['purchaseCan'] ?? json['purchase_can']);
    final rate = _parseDouble(json['rate']);
    final amountRaw = json['lineTotal'] ?? json['amount'];
    final amount = amountRaw != null
        ? _parseDouble(amountRaw)
        : (purchase * rate);

    return CardEntryItem(
      cardId: _parseInt(json['cardId'] ?? json['card_id'] ?? json['id']),
      customerId: _parseInt(json['customerId'] ?? json['customer_id']),
      customerName:
          (json['customerName'] ?? json['customer_name']) as String? ?? '',
      customerContact:
          (json['customerContact'] ?? json['customer_contact']) as String? ??
          '',
      vendorId: _parseInt(json['vendorId'] ?? json['vendor_id']),
      driverId: _parseInt(json['driverId'] ?? json['driver_id']),
      productId: _parseInt(json['productId'] ?? json['product_id']),
      productName:
          (json['productName'] ?? json['product_name']) as String? ?? '',
      date: (json['date'] as String?) ?? '',
      time: (json['time'] as String?) ?? '',
      purchaseCan: purchase,
      emptyCan: _parseInt(json['emptyCan'] ?? json['empty_can']),
      balanceCan: _parseInt(json['balanceCan'] ?? json['balance_can']),
      rate: rate,
      gstPercent: _parseDouble(json['gstPercent']),
      amount: amount,
      returnable: _parseYesBool(json['returnable'], fallback: true),
      deliveredBy: (json['deliveredBy'] ?? json['delivered_by']) as String?,
      canEdit: json['canEdit'] == true,
      isManualBalance:
          json['isManualBalance'] == true ||
          json['is_manual_balance'] == 1 ||
          json['is_manual_balance'] == true,
      balanceNote: (json['balanceNote'] ?? json['balance_note']) as String?,
      adjustedBy: (json['adjustedBy'] ?? json['adjusted_by']) as String?,
    );
  }
}

class DailyCardsSummary {
  const DailyCardsSummary({
    this.totalPurchaseCan = 0,
    this.totalEmptyCan = 0,
    this.totalAmount = 0,
  });

  final double totalPurchaseCan;
  final int totalEmptyCan;
  final double totalAmount;

  factory DailyCardsSummary.fromJson(Map<String, dynamic> json) {
    return DailyCardsSummary(
      totalPurchaseCan: _parseDouble(json['totalPurchaseCan']),
      totalEmptyCan: _parseInt(json['totalEmptyCan']),
      totalAmount: _parseDouble(json['totalAmount']),
    );
  }
}

class DailyCardsResponse {
  const DailyCardsResponse({
    required this.items,
    required this.summary,
    this.total = 0,
    this.page = 1,
    this.limit = 50,
  });

  final List<CardEntryItem> items;
  final DailyCardsSummary summary;
  final int total;
  final int page;
  final int limit;

  factory DailyCardsResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final rawSummary =
        json['summary'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final rawPagination =
        json['pagination'] as Map<String, dynamic>? ??
        const <String, dynamic>{};

    return DailyCardsResponse(
      items: rawItems
          .map((e) => CardEntryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      summary: DailyCardsSummary.fromJson(rawSummary),
      total: _parseInt(rawPagination['total'], rawItems.length),
      page: _parseInt(rawPagination['page'], 1),
      limit: _parseInt(rawPagination['limit'], 50),
    );
  }
}

class PendingDelivery {
  const PendingDelivery({required this.id, required this.qty, this.time = '', this.quotedRate, this.quotedGst});
  final num? quotedRate;
  final num? quotedGst;

  final int id;
  final int qty;
  final String time;

  factory PendingDelivery.fromJson(Map<String, dynamic> json) =>
      PendingDelivery(
        id: _parseInt(json['id']),
        quotedRate: json['quotedRate'] as num?,
        quotedGst: json['quotedGst'] as num?,
        qty: _parseInt(json['qty']),
        time: json['deliveryTime'] as String? ?? '',
      );
}

class CardEntryPreview {
  final double gstPercent;
  double taxFor(num qty) {
    final basePaise = (qty * (rate * 100).round()).round();
    return (basePaise * (gstPercent * 100).round() / 20000).round() / 50;
  }
  double totalFor(num qty) => (qty * (rate * 100).round()).round() / 100 + taxFor(qty);
  const CardEntryPreview({
    this.gstPercent = 0,
    required this.customerId,
    required this.customerName,
    required this.productId,
    required this.productName,
    required this.rate,
    required this.returnable,
    required this.previousBottleBalance,
    this.checkStock = false,
    this.currentStock = 0,
    this.stockDate,
    this.pendingOrderQty = 0,
    this.pendingOrders = const [],
    this.existingQuantities = const [],
  });

  final int customerId;
  final String customerName;
  final int productId;
  final String productName;
  final double rate;
  final bool returnable;
  final int previousBottleBalance;
  final bool checkStock;
  final int currentStock;
  final String? stockDate;
  final double pendingOrderQty;
  final List<PendingDelivery> pendingOrders;
  final List<num> existingQuantities;

  factory CardEntryPreview.fromJson(Map<String, dynamic> json) {
    return CardEntryPreview(
      gstPercent: _parseDouble(json['gstPercent']),
      customerId: _parseInt(json['customerId']),
      customerName: (json['customerName'] as String?) ?? '',
      productId: _parseInt(json['productId']),
      productName: (json['productName'] as String?) ?? '',
      rate: _parseDouble(json['rate']),
      returnable: _parseYesBool(json['returnable'], fallback: true),
      previousBottleBalance: _parseInt(json['previousBottleBalance']),
      checkStock: _parseYesBool(json['checkStock']),
      currentStock: _parseInt(json['currentStock']),
      stockDate: json['stockDate'] as String?,
      existingQuantities: (json['existingQuantities'] as List? ?? const []).whereType<num>().toList(),
      pendingOrders: (json['pendingOrders'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PendingDelivery.fromJson)
          .toList(),
      pendingOrderQty: _parseDouble(json['pendingOrderQty']),
    );
  }

  /// Calculates live projected jar balance for entered `sold` and `empty`.
  int projectedBalance({required num sold, required int empty}) {
    if (!returnable) return 0;
    return previousBottleBalance + sold.round() - empty;
  }
}

class MonthlyCardProductInfo {
  const MonthlyCardProductInfo({
    required this.id,
    required this.name,
    this.unit = '',
    this.screenName = '',
    this.columns = const ['Date', 'Sold', 'Empty', 'Balance'],
    this.returnable = true,
  });

  final int id;
  final String name;
  final String unit;
  final String screenName;
  final List<String> columns;
  final bool returnable;

  factory MonthlyCardProductInfo.fromJson(Map<String, dynamic> json) {
    return MonthlyCardProductInfo(
      id: _parseInt(json['id']),
      name: (json['name'] as String?) ?? '',
      unit: (json['unit'] as String?) ?? '',
      screenName: (json['screenName'] as String?) ?? '',
      columns:
          (json['columns'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['Date', 'Sold', 'Empty', 'Balance'],
      returnable: _parseYesBool(json['returnable'], fallback: true),
    );
  }
}

class MonthlyCardTotals {
  const MonthlyCardTotals({
    this.sold = 0,
    this.empty = 0,
    this.amount = 0,
    this.latestBalance = 0,
  });

  final double sold;
  final int empty;
  final double amount;
  final int latestBalance;

  factory MonthlyCardTotals.fromJson(Map<String, dynamic> json) {
    return MonthlyCardTotals(
      sold: _parseDouble(json['sold'] ?? json['totalSold']),
      empty: _parseInt(json['empty'] ?? json['totalEmpty']),
      amount: _parseDouble(json['amount'] ?? json['totalAmount']),
      latestBalance: _parseInt(
        json['latestBalance'] ?? json['balance'] ?? json['totalBalance'],
      ),
    );
  }
}

class MonthlyCardResponse {
  const MonthlyCardResponse({
    required this.customerId,
    required this.customerName,
    this.customerContact = '',
    required this.product,
    required this.year,
    required this.month,
    required this.items,
    required this.totals,
  });

  final int customerId;
  final String customerName;
  final String customerContact;
  final MonthlyCardProductInfo product;
  final int year;
  final int month;
  final List<CardEntryItem> items;
  final MonthlyCardTotals totals;

  factory MonthlyCardResponse.fromJson(Map<String, dynamic> json) {
    final cust =
        json['customer'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final prod =
        json['product'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final period =
        json['period'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final totalsJson =
        json['totals'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final rawItems = json['items'] as List<dynamic>? ?? const [];

    return MonthlyCardResponse(
      customerId: _parseInt(cust['id'] ?? cust['customerId']),
      customerName: (cust['name'] as String?) ?? '',
      customerContact: (cust['contact'] as String?) ?? '',
      product: MonthlyCardProductInfo.fromJson(prod),
      year: _parseInt(period['year'], DateTime.now().year),
      month: _parseInt(period['month'], DateTime.now().month),
      items: rawItems
          .map((e) => CardEntryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      totals: MonthlyCardTotals.fromJson(totalsJson),
    );
  }
}

class CardPeriodRow {
  const CardPeriodRow({
    required this.label,
    this.year = 0,
    this.month,
    this.sold = 0,
    this.empty = 0,
    this.amount = 0,
    this.balance = 0,
  });

  final String label;
  final int year;
  final int? month;
  final double sold;
  final int empty;
  final double amount;
  final int balance;

  factory CardPeriodRow.fromJson(Map<String, dynamic> json) {
    final year = _parseInt(json['year']);
    final month = json['month'] != null ? _parseInt(json['month']) : null;
    final label =
        (json['label'] as String?) ??
        (json['monthName'] as String?) ??
        (month != null ? '$month/$year' : '$year');

    return CardPeriodRow(
      label: label,
      year: year,
      month: month,
      sold: _parseDouble(json['sold'] ?? json['totalSold']),
      empty: _parseInt(json['empty'] ?? json['totalEmpty']),
      amount: _parseDouble(json['amount'] ?? json['totalAmount']),
      balance: _parseInt(
        json['balance'] ?? json['latestBalance'] ?? json['balanceCan'],
      ),
    );
  }
}

class CardPeriodSummaryResponse {
  const CardPeriodSummaryResponse({
    required this.periods,
    required this.totals,
  });

  final List<CardPeriodRow> periods;
  final MonthlyCardTotals totals;

  factory CardPeriodSummaryResponse.fromJson(Map<String, dynamic> json) {
    final rawPeriods = json['periods'] as List<dynamic>? ?? const [];
    final totalsJson =
        json['totals'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return CardPeriodSummaryResponse(
      periods: rawPeriods
          .map((e) => CardPeriodRow.fromJson(e as Map<String, dynamic>))
          .toList(),
      totals: MonthlyCardTotals.fromJson(totalsJson),
    );
  }
}
