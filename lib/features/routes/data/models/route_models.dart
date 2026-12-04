import '../../../customers/data/models/customer_models.dart';

/// Delivery route and ordered customer sheet models (`/api/v1/routes/*`).
class RouteItem {
  const RouteItem({
    required this.routeId,
    required this.name,
    this.datetime = '',
    this.customerCount = 0,
    this.customerIds = const [],
  });

  final int routeId;
  final String name;
  final String datetime;
  final int customerCount;
  final List<int> customerIds;

  factory RouteItem.fromJson(Map<String, dynamic> json) {
    return RouteItem(
      routeId: (json['routeId'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      datetime: (json['datetime'] as String?) ?? '',
      customerCount: (json['customerCount'] as num?)?.toInt() ?? 0,
      customerIds: (json['customerIds'] as List<dynamic>? ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is RouteItem && other.routeId == routeId;

  @override
  int get hashCode => routeId.hashCode;
}

class RouteSheetCustomer {
  const RouteSheetCustomer({
    required this.customerId,
    required this.position,
    required this.name,
    this.contactCode = '91',
    this.contact,
    this.address = '',
    this.map = '',
    this.summary = const CustomerSummary(),
  });

  final int customerId;
  final int position;
  final String name;
  final String contactCode;
  final String? contact;
  final String address;
  final String map;
  final CustomerSummary summary;

  factory RouteSheetCustomer.fromJson(Map<String, dynamic> json) {
    return RouteSheetCustomer(
      customerId: (json['customerId'] as num?)?.toInt() ?? 0,
      position: (json['position'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      contactCode: (json['contactCode'] ?? '91').toString(),
      contact: json['contact'] as String?,
      address: (json['address'] as String?) ?? '',
      map: (json['map'] as String?) ?? '',
      summary: json['summary'] is Map<String, dynamic>
          ? CustomerSummary.fromJson(json['summary'] as Map<String, dynamic>)
          : const CustomerSummary(),
    );
  }
}

class RouteDeliverySheet {
  const RouteDeliverySheet({
    required this.routeId,
    required this.name,
    required this.customers,
    this.totalSold = 0,
    this.totalEmpty = 0,
    this.totalBottleBalance = 0,
  });

  final int routeId;
  final String name;
  final List<RouteSheetCustomer> customers;
  final int totalSold;
  final int totalEmpty;
  final int totalBottleBalance;

  factory RouteDeliverySheet.fromJson(Map<String, dynamic> json) {
    final totals = json['totals'] as Map<String, dynamic>? ?? const {};
    return RouteDeliverySheet(
      routeId: (json['routeId'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      customers: (json['customers'] as List<dynamic>? ?? const [])
          .map((e) => RouteSheetCustomer.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalSold: (totals['sold'] as num?)?.toInt() ?? 0,
      totalEmpty: (totals['empty'] as num?)?.toInt() ?? 0,
      totalBottleBalance: (totals['bottleBalance'] as num?)?.toInt() ?? 0,
    );
  }
}
