/// Data models for `/api/v1/notifications/*`, `/reference/app-version`, and `/telemetry/*`.
int _nInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? fallback;
  return fallback;
}

class NotificationVisibility {
  const NotificationVisibility({
    this.customer = false,
    this.vendor = false,
    this.driver = false,
  });

  final bool customer;
  final bool vendor;
  final bool driver;

  factory NotificationVisibility.fromJson(Map<String, dynamic> json) {
    return NotificationVisibility(
      customer: json['customer'] == true,
      vendor: json['vendor'] == true,
      driver: json['driver'] == true,
    );
  }
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.text,
    this.type = 'alert',
    this.date = '',
    this.datetime = '',
    this.link = '',
    this.customerId = 0,
    this.customerName,
    this.driverId = 0,
    this.vendorId = 0,
    this.visibility = const NotificationVisibility(),
  });

  final int id;
  final String title;
  final String text;
  final String type;
  final String date;
  final String datetime;
  final String link;
  final int customerId;
  final String? customerName;
  final int driverId;
  final int vendorId;
  final NotificationVisibility visibility;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    final vis =
        json['visibility'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return NotificationItem(
      id: _nInt(json['id']),
      title: (json['title'] as String?) ?? '',
      text: (json['text'] as String?) ?? '',
      type: (json['type'] as String?) ?? 'alert',
      date: (json['date'] as String?) ?? '',
      datetime: (json['datetime'] as String?) ?? '',
      link: (json['link'] as String?) ?? '',
      customerId: _nInt(json['customerId']),
      customerName: json['customerName'] as String?,
      driverId: _nInt(json['driverId']),
      vendorId: _nInt(json['vendorId']),
      visibility: NotificationVisibility.fromJson(vis),
    );
  }
}

class NotificationsListResponse {
  const NotificationsListResponse({
    required this.items,
    this.total = 0,
  });

  final List<NotificationItem> items;
  final int total;

  factory NotificationsListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final pagination =
        json['pagination'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return NotificationsListResponse(
      items: rawItems
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: _nInt(pagination['total'], rawItems.length),
    );
  }
}

class MessagingStatus {
  const MessagingStatus({
    this.emailProvider = 'none',
    this.smtpConfigured = false,
    this.whatsappEnabled = false,
    this.whatsappStatus = 'deferred',
    this.pushEnabled = false,
    this.matchingVendorInWindow = false,
  });

  final String emailProvider;
  final bool smtpConfigured;
  final bool whatsappEnabled;
  final String whatsappStatus;
  final bool pushEnabled;
  final bool matchingVendorInWindow;

  factory MessagingStatus.fromJson(Map<String, dynamic> json) {
    final email =
        json['email'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final wa =
        json['whatsapp'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final push =
        json['push'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final cron =
        json['cronJobs'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    return MessagingStatus(
      emailProvider: (email['provider'] as String?) ?? 'none',
      smtpConfigured: email['smtpConfigured'] == true,
      whatsappEnabled: wa['enabled'] == true,
      whatsappStatus: (wa['status'] as String?) ?? 'deferred',
      pushEnabled: push['enabled'] == true,
      matchingVendorInWindow: cron['matchingVendorInWindow'] == true,
    );
  }
}

class AppVersionCheckResult {
  const AppVersionCheckResult({
    required this.appType,
    required this.currentVersion,
    required this.latestVersion,
    required this.upToDate,
    required this.status,
  });

  final String appType;
  final num currentVersion;
  final num latestVersion;
  final bool upToDate;
  final String status;

  factory AppVersionCheckResult.fromJson(Map<String, dynamic> json) {
    return AppVersionCheckResult(
      appType: (json['appType'] as String?) ?? 'vendor',
      currentVersion: (json['currentVersion'] as num?) ?? 1,
      latestVersion: (json['latestVersion'] as num?) ?? 1,
      upToDate: json['upToDate'] != false,
      status: (json['status'] as String?) ?? 'updated',
    );
  }
}

class WebinarBannerResult {
  const WebinarBannerResult({
    this.show = false,
    this.name,
    this.image,
    this.link,
  });

  final bool show;
  final String? name;
  final String? image;
  final String? link;

  factory WebinarBannerResult.fromJson(Map<String, dynamic> json) {
    final ad = json['ad'] as Map<String, dynamic>?;
    return WebinarBannerResult(
      show: json['show'] == true,
      name: ad?['name'] as String?,
      image: ad?['image'] as String?,
      link: ad?['link'] as String?,
    );
  }
}
