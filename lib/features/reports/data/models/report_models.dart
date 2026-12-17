import 'package:intl/intl.dart';

/// Data models for `/api/v1/reports/*` endpoints.
double _rDouble(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim()) ?? fallback;
  return fallback;
}

int _rInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? fallback;
  return fallback;
}

class ReportChartPoint {
  const ReportChartPoint({
    required this.label,
    required this.value,
    this.secondaryValue = 0,
  });

  final String label;
  final double value;
  final double secondaryValue;
}

class ReportPagination {
  const ReportPagination({
    this.page = 1,
    this.limit = 50,
    this.total = 0,
    this.totalPages = 1,
    this.hasMore = false,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final bool hasMore;

  factory ReportPagination.fromJson(Map<String, dynamic>? json, int fallbackCount) {
    if (json == null) {
      return ReportPagination(total: fallbackCount);
    }
    return ReportPagination(
      page: _rInt(json['page'], 1),
      limit: _rInt(json['limit'], 50),
      total: _rInt(json['total'], fallbackCount),
      totalPages: _rInt(json['totalPages'], 1),
      hasMore: json['hasMore'] == true,
    );
  }
}

List<ReportChartPoint> _parseServerChartPoints(Object? raw) {
  if (raw is! List) return const [];
  return raw.map((item) {
    final m = item as Map<String, dynamic>;
    final date = (m['date'] as String?) ?? '';
    final parsed = DateTime.tryParse(date);
    final label = parsed != null ? DateFormat('E').format(parsed) : date;
    return ReportChartPoint(label: label, value: _rDouble(m['value']));
  }).toList();
}

class CardReportEntry {
  const CardReportEntry({
    required this.cardId,
    required this.date,
    this.time = '',
    required this.sold,
    required this.empty,
    required this.balance,
    required this.rate,
    required this.lineTotal,
    this.returnable = true,
  });

  final int cardId;
  final String date;
  final String time;
  final double sold;
  final int empty;
  final int balance;
  final double rate;
  final double lineTotal;
  final bool returnable;

  factory CardReportEntry.fromJson(Map<String, dynamic> json) {
    return CardReportEntry(
      cardId: _rInt(json['cardId']),
      date: (json['date'] as String?) ?? '',
      time: (json['time'] as String?) ?? '',
      sold: _rDouble(json['sold']),
      empty: _rInt(json['empty']),
      balance: _rInt(json['balance']),
      rate: _rDouble(json['rate']),
      lineTotal: _rDouble(json['lineTotal']),
      returnable: json['returnable'] != false,
    );
  }
}

class CardReportProductBucket {
  const CardReportProductBucket({
    required this.productId,
    required this.productName,
    this.sold = 0,
    this.empty = 0,
    this.amount = 0,
    this.latestBalance = 0,
    this.entries = const [],
  });

  final int productId;
  final String productName;
  final double sold;
  final int empty;
  final double amount;
  final int latestBalance;
  final List<CardReportEntry> entries;

  factory CardReportProductBucket.fromJson(Map<String, dynamic> json) {
    final totals =
        json['totals'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final rawEntries = json['entries'] as List<dynamic>? ?? const [];

    return CardReportProductBucket(
      productId: _rInt(json['productId']),
      productName: (json['productName'] as String?) ?? '',
      sold: _rDouble(totals['sold']),
      empty: _rInt(totals['empty']),
      amount: _rDouble(totals['amount']),
      latestBalance: _rInt(totals['latestBalance']),
      entries: rawEntries
          .map((e) => CardReportEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class CardReportCustomerBucket {
  const CardReportCustomerBucket({
    required this.customerId,
    required this.customerName,
    this.products = const [],
    this.sold = 0,
    this.empty = 0,
    this.amount = 0,
    this.latestBalance = 0,
  });

  final int customerId;
  final String customerName;
  final List<CardReportProductBucket> products;
  final double sold;
  final int empty;
  final double amount;
  final int latestBalance;

  factory CardReportCustomerBucket.fromJson(Map<String, dynamic> json) {
    final totals =
        json['totals'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final rawProds = json['products'] as List<dynamic>? ?? const [];

    return CardReportCustomerBucket(
      customerId: _rInt(json['customerId']),
      customerName: (json['customerName'] as String?) ?? '',
      products: rawProds
          .map((e) => CardReportProductBucket.fromJson(e as Map<String, dynamic>))
          .toList(),
      sold: _rDouble(totals['sold']),
      empty: _rInt(totals['empty']),
      amount: _rDouble(totals['amount']),
      latestBalance: _rInt(totals['latestBalance']),
    );
  }
}

class CardReportResponse {
  const CardReportResponse({
    this.vendorName = '',
    required this.fromDate,
    required this.toDate,
    this.customers = const [],
    this.totalSold = 0,
    this.totalEmpty = 0,
    this.totalAmount = 0,
    this.totalBalance = 0,
    this.chartPoints = const [],
    this.pagination = const ReportPagination(),
  });

  final String vendorName;
  final String fromDate;
  final String toDate;
  final List<CardReportCustomerBucket> customers;
  final double totalSold;
  final int totalEmpty;
  final double totalAmount;
  final int totalBalance;
  final List<ReportChartPoint> chartPoints;
  final ReportPagination pagination;

  factory CardReportResponse.fromJson(Map<String, dynamic> json) {
    final range =
        json['range'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final grand = json['grandTotals'] as Map<String, dynamic>? ??
        const <String, dynamic>{};
    final rawCustomers = json['customers'] as List<dynamic>? ?? const [];
    final customers = rawCustomers
        .map((e) => CardReportCustomerBucket.fromJson(e as Map<String, dynamic>))
        .toList();

    return CardReportResponse(
      vendorName: (json['vendorName'] as String?) ?? '',
      fromDate: (range['fromDate'] as String?) ?? '',
      toDate: (range['toDate'] as String?) ?? '',
      customers: customers,
      totalSold: _rDouble(grand['sold']),
      totalEmpty: _rInt(grand['empty']),
      totalAmount: _rDouble(grand['amount']),
      totalBalance: _rInt(grand['balance']),
      chartPoints: _parseServerChartPoints(json['chartPoints']),
      pagination: ReportPagination.fromJson(
        json['pagination'] as Map<String, dynamic>?,
        customers.length,
      ),
    );
  }

  /// Builds up to 7 date-grouped bar chart points for `fl_chart`.
  List<ReportChartPoint> buildChartPoints() {
    if (chartPoints.isNotEmpty) return chartPoints;
    final byDate = <String, double>{};
    for (final c in customers) {
      for (final p in c.products) {
        for (final e in p.entries) {
          byDate[e.date] = (byDate[e.date] ?? 0) + e.sold;
        }
      }
    }
    if (byDate.isEmpty) {
      return customers
          .take(7)
          .map(
            (c) => ReportChartPoint(
              label: c.customerName.split(' ').first,
              value: c.sold,
            ),
          )
          .toList();
    }
    final sortedDates = byDate.keys.toList()..sort();
    final slice = sortedDates.length > 7
        ? sortedDates.sublist(sortedDates.length - 7)
        : sortedDates;
    return slice.map((d) {
      final parsed = DateTime.tryParse(d);
      final label = parsed != null ? DateFormat('E').format(parsed) : d;
      return ReportChartPoint(label: label, value: byDate[d] ?? 0);
    }).toList();
  }
}

class PaymentReportCustomerBucket {
  const PaymentReportCustomerBucket({
    required this.customerId,
    required this.customerName,
    this.totalAmount = 0,
    this.paymentCount = 0,
    this.datesAndAmounts = const [],
  });

  final int customerId;
  final String customerName;
  final double totalAmount;
  final int paymentCount;
  final List<({String date, double amount})> datesAndAmounts;

  factory PaymentReportCustomerBucket.fromJson(Map<String, dynamic> json) {
    final rawPayments = json['payments'] as List<dynamic>? ?? const [];
    return PaymentReportCustomerBucket(
      customerId: _rInt(json['customerId']),
      customerName: (json['customerName'] as String?) ?? '',
      totalAmount: _rDouble(json['totalAmount']),
      paymentCount: rawPayments.length,
      datesAndAmounts: rawPayments.map((p) {
        final m = p as Map<String, dynamic>;
        return (
          date: (m['date'] as String?) ?? '',
          amount: _rDouble(m['amount']),
        );
      }).toList(),
    );
  }
}

class PaymentReportResponse {
  const PaymentReportResponse({
    this.vendorName = '',
    required this.fromDate,
    required this.toDate,
    this.customers = const [],
    this.grandTotal = 0,
    this.chartPoints = const [],
    this.pagination = const ReportPagination(),
  });

  final String vendorName;
  final String fromDate;
  final String toDate;
  final List<PaymentReportCustomerBucket> customers;
  final double grandTotal;
  final List<ReportChartPoint> chartPoints;
  final ReportPagination pagination;

  factory PaymentReportResponse.fromJson(Map<String, dynamic> json) {
    final range =
        json['range'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final rawCustomers = json['customers'] as List<dynamic>? ?? const [];
    final customers = rawCustomers
        .map(
          (e) =>
              PaymentReportCustomerBucket.fromJson(e as Map<String, dynamic>),
        )
        .toList();

    return PaymentReportResponse(
      vendorName: (json['vendorName'] as String?) ?? '',
      fromDate: (range['fromDate'] as String?) ?? '',
      toDate: (range['toDate'] as String?) ?? '',
      customers: customers,
      grandTotal: _rDouble(json['grandTotal']),
      chartPoints: _parseServerChartPoints(json['chartPoints']),
      pagination: ReportPagination.fromJson(
        json['pagination'] as Map<String, dynamic>?,
        customers.length,
      ),
    );
  }

  List<ReportChartPoint> buildChartPoints() {
    if (chartPoints.isNotEmpty) return chartPoints;
    final byDate = <String, double>{};
    for (final c in customers) {
      for (final p in c.datesAndAmounts) {
        byDate[p.date] = (byDate[p.date] ?? 0) + p.amount;
      }
    }
    final sorted = byDate.keys.toList()..sort();
    final slice =
        sorted.length > 7 ? sorted.sublist(sorted.length - 7) : sorted;
    return slice.map((d) {
      final parsed = DateTime.tryParse(d);
      final label = parsed != null ? DateFormat('E').format(parsed) : d;
      return ReportChartPoint(label: label, value: byDate[d] ?? 0);
    }).toList();
  }
}

class DriverReportBucket {
  const DriverReportBucket({
    required this.driverId,
    required this.driverName,
    this.soldQty = 0,
    this.emptyQty = 0,
    this.saleAmount = 0,
    this.collectedAmount = 0,
  });

  final int driverId;
  final String driverName;
  final double soldQty;
  final int emptyQty;
  final double saleAmount;
  final double collectedAmount;

  factory DriverReportBucket.fromJson(Map<String, dynamic> json) {
    final totals =
        json['totals'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    return DriverReportBucket(
      driverId: _rInt(json['driverId']),
      driverName: (json['driverName'] as String?) ?? '',
      soldQty: _rDouble(totals['soldQty']),
      emptyQty: _rInt(totals['emptyQty']),
      saleAmount: _rDouble(totals['saleAmount']),
      collectedAmount: _rDouble(totals['collectedAmount']),
    );
  }
}

class DriverReportResponse {
  const DriverReportResponse({
    this.vendorName = '',
    required this.fromDate,
    required this.toDate,
    this.drivers = const [],
    this.soldQty = 0,
    this.emptyQty = 0,
    this.saleAmount = 0,
    this.collectedAmount = 0,
    this.pagination = const ReportPagination(),
  });

  final String vendorName;
  final String fromDate;
  final String toDate;
  final List<DriverReportBucket> drivers;
  final double soldQty;
  final int emptyQty;
  final double saleAmount;
  final double collectedAmount;
  final ReportPagination pagination;

  factory DriverReportResponse.fromJson(Map<String, dynamic> json) {
    final range =
        json['range'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final grand = json['grandTotals'] as Map<String, dynamic>? ??
        const <String, dynamic>{};
    final rawDrivers = json['drivers'] as List<dynamic>? ?? const [];
    final drivers = rawDrivers
        .map((e) => DriverReportBucket.fromJson(e as Map<String, dynamic>))
        .toList();

    return DriverReportResponse(
      vendorName: (json['vendorName'] as String?) ?? '',
      fromDate: (range['fromDate'] as String?) ?? '',
      toDate: (range['toDate'] as String?) ?? '',
      drivers: drivers,
      soldQty: _rDouble(grand['soldQty']),
      emptyQty: _rInt(grand['emptyQty']),
      saleAmount: _rDouble(grand['saleAmount']),
      collectedAmount: _rDouble(grand['collectedAmount']),
      pagination: ReportPagination.fromJson(
        json['pagination'] as Map<String, dynamic>?,
        drivers.length,
      ),
    );
  }

  List<ReportChartPoint> buildChartPoints() {
    return drivers
        .take(7)
        .map(
          (d) => ReportChartPoint(
            label: d.driverName.split(' ').first,
            value: d.soldQty,
          ),
        )
        .toList();
  }
}
