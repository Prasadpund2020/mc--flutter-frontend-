import '../../../../app/router/session_notifier.dart';

int? _parseInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

/// Authenticated user profile returned by `/auth/*/login`, `/auth/vendor/register`, and `/auth/me`.
class AuthUser {
  const AuthUser({
    required this.role,
    required this.name,
    this.id,
    this.vendorId,
    this.driverId,
    this.customerId,
    this.email,
    this.contact,
    this.contactCode,
    this.logo,
    this.subscriptionType,
    this.endDate,
  });

  final AppUserRole role;
  final String name;
  final String? id;
  final int? vendorId;
  final int? driverId;
  final int? customerId;
  final String? email;
  final String? contact;
  final int? contactCode;
  final String? logo;
  final String? subscriptionType;
  final String? endDate;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final roleStr = (json['role'] as String?)?.toLowerCase();
    final role = switch (roleStr) {
      'driver' => AppUserRole.driver,
      'customer' => AppUserRole.customer,
      _ => AppUserRole.vendor,
    };

    return AuthUser(
      role: role,
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'Monthly Cards',
      id: json['id']?.toString(),
      vendorId: _parseInt(json['vendorId']),
      driverId: _parseInt(json['driverId']),
      customerId: _parseInt(json['customerId']),
      email: json['email'] as String?,
      contact: json['contact']?.toString(),
      contactCode: _parseInt(json['contactCode']),
      logo: json['logo'] as String?,
      subscriptionType: json['subscriptionType'] as String?,
      endDate: json['endDate'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'role': role.name,
        'name': name,
        if (id != null) 'id': id,
        if (vendorId != null) 'vendorId': vendorId,
        if (driverId != null) 'driverId': driverId,
        if (customerId != null) 'customerId': customerId,
        if (email != null) 'email': email,
        if (contact != null) 'contact': contact,
        if (contactCode != null) 'contactCode': contactCode,
        if (logo != null) 'logo': logo,
        if (subscriptionType != null) 'subscriptionType': subscriptionType,
        if (endDate != null) 'endDate': endDate,
      };
}

class AuthSessionResult {
  const AuthSessionResult({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final AuthUser user;

  factory AuthSessionResult.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] as Map<String, dynamic>? ?? const {};
    return AuthSessionResult(
      accessToken: (json['accessToken'] as String?) ?? '',
      refreshToken: (json['refreshToken'] as String?) ?? '',
      user: AuthUser.fromJson(userMap),
    );
  }
}

class CustomerPinStatus {
  const CustomerPinStatus({
    required this.hasPin,
    required this.customerId,
    required this.contact,
  });

  final bool hasPin;
  final int customerId;
  final String contact;

  factory CustomerPinStatus.fromJson(Map<String, dynamic> json) {
    return CustomerPinStatus(
      hasPin: json['hasPin'] == true,
      customerId: _parseInt(json['customerId']) ?? 0,
      contact: (json['contact'] as String?) ?? '',
    );
  }
}

class OtpRequestResult {
  const OtpRequestResult({
    required this.channel,
    required this.maskedTarget,
    required this.challengeToken,
    required this.expiresInSeconds,
  });

  final String channel;
  final String maskedTarget;
  final String challengeToken;
  final int expiresInSeconds;

  bool get isWhatsApp => channel.toLowerCase() == 'whatsapp';

  factory OtpRequestResult.fromJson(Map<String, dynamic> json) {
    return OtpRequestResult(
      channel: (json['channel'] as String?) ?? 'email',
      maskedTarget: (json['maskedTarget'] as String?) ?? '',
      challengeToken: (json['challengeToken'] as String?) ?? '',
      expiresInSeconds: _parseInt(json['expiresInSeconds']) ?? 600,
    );
  }
}

/// Live counts & subscription status from `GET /vendor/usage` for menu badges.
class VendorUsageSummary {
  const VendorUsageSummary({
    this.subscriptionType = 'Free',
    this.effectiveStatus = 'Free',
    this.isFree = true,
    this.isExpired = false,
    this.isPaidActive = false,
    this.daysRemaining = 0,
    this.totalCustomersUsed = 0,
    this.driversUsed = 0,
    this.routesUsed = 0,
  });

  final String subscriptionType;
  final String effectiveStatus;
  final bool isFree;
  final bool isExpired;
  final bool isPaidActive;
  final int daysRemaining;
  final int totalCustomersUsed;
  final int driversUsed;
  final int routesUsed;

  bool get showProLock => isFree || isExpired;

  factory VendorUsageSummary.fromJson(Map<String, dynamic> json) {
    final plan = json['plan'] as Map<String, dynamic>? ?? const {};
    final usage = json['usage'] as Map<String, dynamic>? ?? const {};
    final customers = usage['totalCustomers'] as Map<String, dynamic>? ?? const {};
    final drivers = usage['drivers'] as Map<String, dynamic>? ?? const {};
    final routes = usage['routes'] as Map<String, dynamic>? ?? const {};

    return VendorUsageSummary(
      subscriptionType: (plan['subscriptionType'] as String?) ?? 'Free',
      effectiveStatus: (plan['effectiveStatus'] as String?) ?? 'Free',
      isFree: plan['isFree'] != false,
      isExpired: plan['isExpired'] == true,
      isPaidActive: plan['isPaidActive'] == true,
      daysRemaining: _parseInt(plan['daysRemaining']) ?? 0,
      totalCustomersUsed: _parseInt(customers['used']) ?? 0,
      driversUsed: _parseInt(drivers['used']) ?? 0,
      routesUsed: _parseInt(routes['used']) ?? 0,
    );
  }
}
