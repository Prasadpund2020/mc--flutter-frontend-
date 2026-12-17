/// Driver management, collections, and payout ledger models (`/api/v1/drivers/*`).
class DriverItem {
  const DriverItem({
    required this.id,
    required this.vendorId,
    required this.name,
    this.contactCode = 91,
    this.contact = '',
    this.email = '',
    this.address = '',
    this.status = 'active',
    this.uncollectedAmount = 0,
    this.temporaryPassword,
  });

  final int id;
  final int vendorId;
  final String name;
  final int contactCode;
  final String contact;
  final String email;
  final String address;
  final String status;
  final num uncollectedAmount;
  final String? temporaryPassword;

  bool get isActive => status != 'suspend';

  factory DriverItem.fromJson(Map<String, dynamic> json) {
    return DriverItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      vendorId: (json['vendorId'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      contactCode: (json['contactCode'] as num?)?.toInt() ?? 91,
      contact: (json['contact'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'active',
      uncollectedAmount: (json['uncollectedAmount'] as num?) ?? 0,
      temporaryPassword: json['temporaryPassword'] as String?,
    );
  }
}

class DriverCollectionPayment {
  const DriverCollectionPayment({
    required this.paymentId,
    required this.customerId,
    required this.customerName,
    required this.amount,
    this.date,
    this.time,
    this.paymentMode = '',
    this.paymentText = '',
  });

  final int paymentId;
  final int customerId;
  final String customerName;
  final num amount;
  final String? date;
  final String? time;
  final String paymentMode;
  final String paymentText;

  factory DriverCollectionPayment.fromJson(Map<String, dynamic> json) {
    return DriverCollectionPayment(
      paymentId: (json['paymentId'] as num?)?.toInt() ?? 0,
      customerId: (json['customerId'] as num?)?.toInt() ?? 0,
      customerName: (json['customerName'] as String?) ?? '',
      amount: (json['amount'] as num?) ?? 0,
      date: json['date'] as String?,
      time: json['time'] as String?,
      paymentMode: (json['paymentMode'] as String?) ?? '',
      paymentText: (json['paymentText'] as String?) ?? '',
    );
  }
}

class DriverCollectionBucket {
  const DriverCollectionBucket({
    required this.driverId,
    required this.driverName,
    required this.total,
    required this.payments,
  });

  final int driverId;
  final String driverName;
  final num total;
  final List<DriverCollectionPayment> payments;

  factory DriverCollectionBucket.fromJson(Map<String, dynamic> json) {
    return DriverCollectionBucket(
      driverId: (json['driverId'] as num?)?.toInt() ?? 0,
      driverName: (json['driverName'] as String?) ?? '',
      total: (json['total'] as num?) ?? 0,
      payments: (json['payments'] as List<dynamic>? ?? const [])
          .map((e) => DriverCollectionPayment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class DriverPayoutEntry {
  const DriverPayoutEntry({
    required this.id,
    required this.amount,
    this.date,
    this.time,
    this.paymentMode = 'Cash',
    this.paymentText = '',
  });

  final int id;
  final num amount;
  final String? date;
  final String? time;
  final String paymentMode;
  final String paymentText;

  factory DriverPayoutEntry.fromJson(Map<String, dynamic> json) {
    return DriverPayoutEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?) ?? 0,
      date: json['date'] as String?,
      time: json['time'] as String?,
      paymentMode: (json['paymentMode'] as String?) ?? 'Cash',
      paymentText: (json['paymentText'] as String?) ?? '',
    );
  }
}

class DriverPayoutLedger {
  const DriverPayoutLedger({
    required this.driverId,
    required this.driverName,
    required this.totalPaid,
    required this.payouts,
  });

  final int driverId;
  final String driverName;
  final num totalPaid;
  final List<DriverPayoutEntry> payouts;

  factory DriverPayoutLedger.fromJson(Map<String, dynamic> json) {
    final driver = json['driver'] as Map<String, dynamic>? ?? const {};
    return DriverPayoutLedger(
      driverId: (driver['id'] as num?)?.toInt() ?? 0,
      driverName: (driver['name'] as String?) ?? '',
      totalPaid: (json['totalPaid'] as num?) ?? 0,
      payouts: (json['payouts'] as List<dynamic>? ?? const [])
          .map((e) => DriverPayoutEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class DirectReceipt {
  DirectReceipt.fromJson(Map<String, dynamic> data)
      : id = data['id'] as int,
        driverId = data['driverId'] as int,
        driver = data['driverName'] ?? 'Driver #${data['driverId']}',
        customer = data['customerName'] ?? 'Customer #${data['customerId']}',
        amount = num.parse(data['amount'].toString()),
        reference = data['referenceText'] ?? '',
        mode = data['mode'].toString().toUpperCase(),
        when = "${data['paymentDate']} ${data['paymentTime']}",
        status = data['status'] as String;

  final int id, driverId;
  final String driver, customer, mode, reference, when, status;
  final num amount;
  bool get pending => status == 'pending';
}
