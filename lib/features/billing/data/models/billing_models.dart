/// Data models for `/api/v1/invoices/*` & `/api/v1/statements/*`.
double _bDouble(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim()) ?? fallback;
  return fallback;
}

int _bInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? fallback;
  return fallback;
}

class InvoiceListItem {
  const InvoiceListItem({
    required this.id,
    required this.invoiceNo,
    this.financialYear = '',
    required this.invoiceDate,
    required this.customerId,
    this.customerName,
    this.invoiceQuery = '',
  });

  final int id;
  final int invoiceNo;
  final String financialYear;
  final String invoiceDate;
  final int customerId;
  final String? customerName;
  final String invoiceQuery;

  factory InvoiceListItem.fromJson(Map<String, dynamic> json) {
    return InvoiceListItem(
      id: _bInt(json['id']),
      invoiceNo: _bInt(json['invoiceNo']),
      financialYear: (json['financialYear'] as String?) ?? '',
      invoiceDate: (json['invoiceDate'] as String?) ?? '',
      customerId: _bInt(json['customerId']),
      customerName: json['customerName'] as String?,
      invoiceQuery: (json['invoiceQuery'] as String?) ?? '',
    );
  }
}

class InvoiceLineItem {
  const InvoiceLineItem({
    required this.srNo,
    required this.productId,
    required this.productName,
    required this.qty,
    required this.rate,
    required this.amount,
    this.gstPercent = 18,
  });

  final int srNo;
  final int productId;
  final String productName;
  final double qty;
  final double rate;
  final double amount;
  final double gstPercent;

  factory InvoiceLineItem.fromJson(Map<String, dynamic> json) {
    return InvoiceLineItem(
      srNo: _bInt(json['srNo']),
      productId: _bInt(json['productId']),
      productName: (json['productName'] as String?) ?? '',
      qty: _bDouble(json['qty']),
      rate: _bDouble(json['rate']),
      amount: _bDouble(json['amount']),
      gstPercent: _bDouble(json['gstPercent'], 18),
    );
  }
}

class InvoiceTaxLine {
  const InvoiceTaxLine({
    required this.gstPercent,
    required this.halfPercent,
    required this.taxableAmount,
    required this.sgstAmount,
    required this.cgstAmount,
  });

  final double gstPercent;
  final double halfPercent;
  final double taxableAmount;
  final double sgstAmount;
  final double cgstAmount;

  factory InvoiceTaxLine.fromJson(Map<String, dynamic> json) {
    return InvoiceTaxLine(
      gstPercent: _bDouble(json['gstPercent']),
      halfPercent: _bDouble(json['halfPercent']),
      taxableAmount: _bDouble(json['taxableAmount']),
      sgstAmount: _bDouble(json['sgstAmount']),
      cgstAmount: _bDouble(json['cgstAmount']),
    );
  }
}

class InvoicePreviewData {
  const InvoicePreviewData({
    this.id,
    this.invoiceNo,
    this.financialYear,
    this.invoiceDate,
    required this.vendorName,
    this.vendorAddress = '',
    this.vendorGst,
    required this.customerId,
    required this.customerName,
    this.customerAddress = '',
    this.customerGst,
    this.includeGst = false,
    this.lineItems = const [],
    this.taxBreakdown = const [],
    this.totalQty = 0,
    this.subtotal = 0,
    this.sgstTotal = 0,
    this.cgstTotal = 0,
    this.totalTax = 0,
    this.grandTotal = 0,
    this.amountInWords = '',
  });

  final int? id;
  final int? invoiceNo;
  final String? financialYear;
  final String? invoiceDate;
  final String vendorName;
  final String vendorAddress;
  final String? vendorGst;
  final int customerId;
  final String customerName;
  final String customerAddress;
  final String? customerGst;
  final bool includeGst;
  final List<InvoiceLineItem> lineItems;
  final List<InvoiceTaxLine> taxBreakdown;
  final double totalQty;
  final double subtotal;
  final double sgstTotal;
  final double cgstTotal;
  final double totalTax;
  final double grandTotal;
  final String amountInWords;

  factory InvoicePreviewData.fromJson(Map<String, dynamic> json) {
    final vendor =
        json['vendor'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final cust =
        json['customer'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final totals =
        json['totals'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final rawItems = json['lineItems'] as List<dynamic>? ?? const [];
    final rawTax = json['taxBreakdown'] as List<dynamic>? ?? const [];

    return InvoicePreviewData(
      id: json['id'] != null ? _bInt(json['id']) : null,
      invoiceNo: json['invoiceNo'] != null ? _bInt(json['invoiceNo']) : null,
      financialYear: json['financialYear'] as String?,
      invoiceDate: json['invoiceDate'] as String?,
      vendorName: (vendor['name'] as String?) ?? '',
      vendorAddress: (vendor['address'] as String?) ?? '',
      vendorGst: vendor['gst'] as String?,
      customerId: _bInt(cust['customerId']),
      customerName: (cust['name'] as String?) ?? '',
      customerAddress: (cust['address'] as String?) ?? '',
      customerGst: cust['gst'] as String?,
      includeGst: json['includeGst'] == true,
      lineItems: rawItems
          .map((e) => InvoiceLineItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      taxBreakdown: rawTax
          .map((e) => InvoiceTaxLine.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalQty: _bDouble(totals['totalQty']),
      subtotal: _bDouble(totals['subtotal']),
      sgstTotal: _bDouble(totals['sgstTotal']),
      cgstTotal: _bDouble(totals['cgstTotal']),
      totalTax: _bDouble(totals['totalTax']),
      grandTotal: _bDouble(totals['grandTotal']),
      amountInWords: (totals['amountInWords'] as String?) ?? '',
    );
  }
}

class NextInvoiceNumberInfo {
  const NextInvoiceNumberInfo({
    required this.nextInvoiceNo,
    required this.financialYear,
  });

  final int nextInvoiceNo;
  final String financialYear;

  factory NextInvoiceNumberInfo.fromJson(Map<String, dynamic> json) {
    return NextInvoiceNumberInfo(
      nextInvoiceNo: _bInt(json['nextInvoiceNo'], 1),
      financialYear: (json['financialYear'] as String?) ?? '',
    );
  }
}

class StatementMonthRow {
  const StatementMonthRow({
    required this.month,
    this.monthQty = 0,
    this.monthBilled = 0,
    this.monthPaid = 0,
    this.monthPending = 0,
    this.runningClosingBalance = 0,
  });

  final String month;
  final double monthQty;
  final double monthBilled;
  final double monthPaid;
  final double monthPending;
  final double runningClosingBalance;

  factory StatementMonthRow.fromJson(Map<String, dynamic> json) {
    return StatementMonthRow(
      month: (json['month'] as String?) ?? '',
      monthQty: _bDouble(json['monthQty']),
      monthBilled: _bDouble(json['monthBilled']),
      monthPaid: _bDouble(json['monthPaid']),
      monthPending: _bDouble(json['monthPending']),
      runningClosingBalance: _bDouble(json['runningClosingBalance']),
    );
  }
}

class CustomerStatementData {
  const CustomerStatementData({
    required this.vendorName,
    required this.customerId,
    required this.customerName,
    required this.fromMonth,
    required this.toMonth,
    this.openingBalance = 0,
    this.months = const [],
    this.totalQty = 0,
    this.totalBilled = 0,
    this.totalPaid = 0,
    this.closingBalance = 0,
  });

  final String vendorName;
  final int customerId;
  final String customerName;
  final String fromMonth;
  final String toMonth;
  final double openingBalance;
  final List<StatementMonthRow> months;
  final double totalQty;
  final double totalBilled;
  final double totalPaid;
  final double closingBalance;

  factory CustomerStatementData.fromJson(Map<String, dynamic> json) {
    final vendor =
        json['vendor'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final cust =
        json['customer'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final range =
        json['range'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final summary =
        json['summary'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final rawMonths = json['months'] as List<dynamic>? ?? const [];

    return CustomerStatementData(
      vendorName: (vendor['name'] as String?) ?? '',
      customerId: _bInt(cust['customerId']),
      customerName: (cust['name'] as String?) ?? '',
      fromMonth: (range['fromMonth'] as String?) ?? '',
      toMonth: (range['toMonth'] as String?) ?? '',
      openingBalance: _bDouble(json['openingBalance']),
      months: rawMonths
          .map((e) => StatementMonthRow.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalQty: _bDouble(summary['totalQty']),
      totalBilled: _bDouble(summary['totalBilled']),
      totalPaid: _bDouble(summary['totalPaid']),
      closingBalance: _bDouble(summary['closingBalance']),
    );
  }
}
