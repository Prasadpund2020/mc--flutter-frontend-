/// Data models for `/api/v1/orders/*` endpoints.
double _parseOrderDouble(Object? value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

int _parseOrderInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

class OrderPermissions {
  const OrderPermissions({
    this.canEdit = false,
    this.canCancel = false,
    this.canPostpone = false,
    this.canComplete = false,
    this.canRemind = false,
  });

  final bool canEdit;
  final bool canCancel;
  final bool canPostpone;
  final bool canComplete;
  final bool canRemind;

  factory OrderPermissions.fromJson(Map<String, dynamic> json) {
    return OrderPermissions(
      canEdit: json['canEdit'] == true,
      canCancel: json['canCancel'] == true,
      canPostpone: json['canPostpone'] == true,
      canComplete: json['canComplete'] == true,
      canRemind: json['canRemind'] == true,
    );
  }
}

class OrderItem {
  const OrderItem({
    required this.id,
    required this.customerId,
    this.customerName = '',
    this.customerContact = '',
    this.vendorId = 0,
    this.driverId = 0,
    required this.productId,
    required this.productName,
    required this.date,
    required this.qty,
    this.status = 'pending',
    this.placedBy = 'vendor',
    this.placedByName = '',
    this.address = '',
    this.deliveryTime = '',
    this.orderType = '',
    this.orderDateTime = '',
    this.orderReminder = '',
    this.permissions = const OrderPermissions(),
  });

  final int id;
  final int customerId;
  final String customerName;
  final String customerContact;
  final int vendorId;
  final int driverId;
  final int productId;
  final String productName;
  final String date;
  final double qty;
  final String status; // 'pending' | 'completed' | 'delete'
  final String placedBy; // 'vendor' | 'driver' | 'customer'
  final String placedByName;
  final String address;
  final String deliveryTime;
  final String orderType;
  final String orderDateTime;
  final String orderReminder;
  final OrderPermissions permissions;

  bool get isOverdue => status == 'overdue';
  bool get isExpired => status == 'expired';
  bool get isPending => status == 'pending' || isOverdue;
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'delete';

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final permJson =
        json['permissions'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return OrderItem(
      id: _parseOrderInt(json['id']),
      customerId: _parseOrderInt(json['customerId']),
      customerName: (json['customerName'] as String?) ?? '',
      customerContact: (json['customerContact'] as String?) ?? '',
      vendorId: _parseOrderInt(json['vendorId']),
      driverId: _parseOrderInt(json['driverId']),
      productId: _parseOrderInt(json['productId']),
      productName: (json['productName'] as String?) ?? '',
      date: (json['date'] as String?) ?? '',
      qty: _parseOrderDouble(json['qty']),
      status: (json['status'] as String?) ?? 'pending',
      placedBy: (json['placedBy'] as String?) ?? 'vendor',
      placedByName: (json['placedByName'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      deliveryTime: (json['deliveryTime'] as String?) ?? '',
      orderType: (json['orderType'] as String?) ?? '',
      orderDateTime: (json['orderDateTime'] as String?) ?? '',
      orderReminder: (json['orderReminder'] as String?) ?? '',
      permissions: OrderPermissions.fromJson(permJson),
    );
  }
}

class OrdersListResponse {
  const OrdersListResponse({
    required this.items,
    this.total = 0,
    this.overdueCount = 0,
    this.page = 1,
    this.limit = 50,
  });

  final List<OrderItem> items;
  final int total;
  final int overdueCount;
  final int page;
  final int limit;

  factory OrdersListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final pagination =
        json['pagination'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return OrdersListResponse(
      items: rawItems
          .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      overdueCount: _parseOrderInt(json['overdueCount']),
      total: _parseOrderInt(pagination['total'], rawItems.length),
      page: _parseOrderInt(pagination['page'], 1),
      limit: _parseOrderInt(pagination['limit'], 50),
    );
  }
}
