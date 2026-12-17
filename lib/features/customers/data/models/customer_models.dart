/// Customer directory, balances, QR, and assigned-product models (`/api/v1/customers/*`).
class CustomerSummary {
  const CustomerSummary({
    this.todaySold = 0,
    this.todayEmpty = 0,
    this.todayProducts = const [],
    this.bottleBalance = 0,
    this.totalPurchase = 0,
    this.totalPaid = 0,
    this.paymentStatus = 'pending',
    this.paymentBalance = 0,
    this.deposit = 0,
    this.dispenser = 0,
    this.lastOrderDate,
  });

  final int todaySold;
  final int todayEmpty;
  final List<String> todayProducts;
  final int bottleBalance;
  final num totalPurchase;
  final num totalPaid;
  final String paymentStatus; // 'pending' | 'advance' | 'settled'
  final num paymentBalance;
  final num deposit;
  final int dispenser;
  final String? lastOrderDate;

  factory CustomerSummary.fromJson(Map<String, dynamic> json) {
    return CustomerSummary(
      todaySold: (json['todaySold'] as num?)?.toInt() ?? 0,
      todayEmpty: (json['todayEmpty'] as num?)?.toInt() ?? 0,
      todayProducts: (json['todayProducts'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      bottleBalance: (json['bottleBalance'] as num?)?.toInt() ?? 0,
      totalPurchase: (json['totalPurchase'] as num?) ?? 0,
      totalPaid: (json['totalPaid'] as num?) ?? 0,
      paymentStatus: (json['paymentStatus'] as String?) ?? 'pending',
      paymentBalance: (json['paymentBalance'] as num?) ?? 0,
      deposit: (json['deposit'] as num?) ?? 0,
      dispenser: (json['dispenser'] as num?)?.toInt() ?? 0,
      lastOrderDate: json['lastOrderDate'] as String?,
    );
  }
}

class CustomerItem {
  const CustomerItem({
    required this.customerId,
    required this.vendorId,
    required this.name,
    this.contactCode = '91',
    this.contact,
    this.email = '',
    this.address = '',
    this.cityId,
    this.cityName,
    this.stateId,
    this.stateName,
    this.countryId,
    this.countryName,
    this.rate = 0,
    this.dueAmount = 0,
    this.balanceCan = 0,
    this.dispenser = 0,
    this.eventCustomer = false,
    this.gst = '',
    this.map = '',
    this.status = 'active',
    this.summary,
    this.temporaryPassword,
  });

  final int customerId;
  final int vendorId;
  final String name;
  final String contactCode;
  final String? contact;
  final String email;
  final String address;
  final int? cityId;
  final String? cityName;
  final int? stateId;
  final String? stateName;
  final int? countryId;
  final String? countryName;
  final num rate;
  final int dueAmount;
  final int balanceCan;
  final int dispenser;
  final bool eventCustomer;
  final String gst;
  final String map;
  final String status;
  final CustomerSummary? summary;
  final String? temporaryPassword;

  bool get isActive => status != 'suspend';

  factory CustomerItem.fromJson(Map<String, dynamic> json) {
    return CustomerItem(
      customerId: (json['customerId'] as num?)?.toInt() ?? 0,
      vendorId: (json['vendorId'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      contactCode: (json['contactCode'] ?? '91').toString(),
      contact: json['contact'] as String?,
      email: (json['email'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      cityId: (json['cityId'] as num?)?.toInt(),
      cityName: json['cityName'] as String?,
      stateId: (json['stateId'] as num?)?.toInt(),
      stateName: json['stateName'] as String?,
      countryId: (json['countryId'] as num?)?.toInt(),
      countryName: json['countryName'] as String?,
      rate: (json['rate'] as num?) ?? 0,
      dueAmount: (json['dueAmount'] as num?)?.toInt() ?? 0,
      balanceCan: (json['balanceCan'] as num?)?.toInt() ?? 0,
      dispenser: (json['dispenser'] as num?)?.toInt() ?? 0,
      eventCustomer: json['eventCustomer'] == true,
      gst: (json['gst'] as String?) ?? '',
      map: (json['map'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'active',
      summary: json['summary'] is Map<String, dynamic>
          ? CustomerSummary.fromJson(json['summary'] as Map<String, dynamic>)
          : null,
      temporaryPassword: json['temporaryPassword'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomerItem && other.customerId == customerId;

  @override
  int get hashCode => customerId.hashCode;
}

class CustomerProductAssignment {
  const CustomerProductAssignment({
    required this.assignmentId,
    required this.productId,
    required this.productName,
    this.unit = '',
    this.rate = 0,
    this.deposit = 0,
    this.dispenser = 0,
    this.balance = 0,
    this.defaultProduct = false,
  });

  final int assignmentId;
  final int productId;
  final String productName;
  final String unit;
  final num rate;
  final num deposit;
  final int dispenser;
  final int balance;
  final bool defaultProduct;

  factory CustomerProductAssignment.fromJson(Map<String, dynamic> json) {
    return CustomerProductAssignment(
      assignmentId:
          (json['id'] as num?)?.toInt() ?? (json['assignmentId'] as num?)?.toInt() ?? 0,
      productId: (json['productId'] as num?)?.toInt() ?? 0,
      productName: (json['productName'] as String?) ?? (json['name'] as String?) ?? '',
      unit: (json['unit'] as String?) ?? '',
      rate: (json['rate'] as num?) ?? 0,
      deposit: (json['deposit'] as num?) ?? 0,
      dispenser: (json['dispenser'] as num?)?.toInt() ?? 0,
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      defaultProduct: json['defaultProduct'] == true || json['defaultProduct'] == 'yes',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomerProductAssignment &&
          other.assignmentId == assignmentId &&
          other.productId == productId;

  @override
  int get hashCode => Object.hash(assignmentId, productId);
}

class CustomerQrData {
  const CustomerQrData({
    required this.customerId,
    required this.customerName,
    required this.qrPayload,
    this.dataUrl = '',
  });

  final int customerId;
  final String customerName;
  final String qrPayload;
  final String dataUrl;

  factory CustomerQrData.fromJson(Map<String, dynamic> json) {
    return CustomerQrData(
      customerId: (json['customerId'] as num?)?.toInt() ?? 0,
      customerName: (json['customerName'] as String?) ?? '',
      qrPayload: (json['qrPayload'] as String?) ?? '',
      dataUrl: (json['dataUrl'] as String?) ?? '',
    );
  }
}
