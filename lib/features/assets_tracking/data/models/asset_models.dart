/// Data models for `/api/v1/deposits/*` & `/api/v1/dispensers/*`.
double _aDouble(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim()) ?? fallback;
  return fallback;
}

int _aInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? fallback;
  return fallback;
}

class CustomerAssetItem {
  const CustomerAssetItem({
    required this.id,
    required this.customerId,
    required this.customerName,
    this.customerContact,
    required this.productId,
    required this.productName,
    this.driverId = 0,
    this.driverName,
    this.deposit = 0,
    this.dispenser = 0,
  });

  final int id;
  final int customerId;
  final String customerName;
  final String? customerContact;
  final int productId;
  final String productName;
  final int driverId;
  final String? driverName;
  final double deposit;
  final int dispenser;

  factory CustomerAssetItem.fromJson(Map<String, dynamic> json) {
    return CustomerAssetItem(
      id: _aInt(json['id']),
      customerId: _aInt(json['customerId']),
      customerName: (json['customerName'] as String?) ?? '',
      customerContact: json['customerContact'] as String?,
      productId: _aInt(json['productId']),
      productName: (json['productName'] as String?) ?? '',
      driverId: _aInt(json['driverId']),
      driverName: json['driverName'] as String?,
      deposit: _aDouble(json['deposit']),
      dispenser: _aInt(json['dispenser']),
    );
  }
}

class CustomerAssetsResponse {
  const CustomerAssetsResponse({
    required this.items,
    this.totalRecords = 0,
    this.totalDeposit = 0,
    this.totalDispensers = 0,
  });

  final List<CustomerAssetItem> items;
  final int totalRecords;
  final double totalDeposit;
  final int totalDispensers;

  factory CustomerAssetsResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final summary =
        json['summary'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return CustomerAssetsResponse(
      items: rawItems
          .map((e) => CustomerAssetItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalRecords: _aInt(summary['totalRecords'], rawItems.length),
      totalDeposit: _aDouble(summary['totalDeposit']),
      totalDispensers: _aInt(summary['totalDispensers']),
    );
  }
}
