import '../../../../core/services/business_timezone.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/router/session_notifier.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/auth_models.dart';

/// Repository for `/api/v1/auth/*` and `/api/v1/vendor/usage` contracts.
class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  Future<AuthSessionResult> loginVendor({
    required String identifier,
    required String password,
    String? gcm,
  }) async {
    final res = await _client.post<AuthSessionResult>(
      ApiEndpoints.vendorLogin,
      skipAuth: true,
      data: {
        'timezone': ?await BusinessTimezone.current(),
        'identifier': identifier.trim(),
        'password': password,
        if (gcm != null && gcm.isNotEmpty) 'gcm': gcm,
      },
      parser: (raw) => AuthSessionResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<AuthSessionResult> loginDriver({
    required String contact,
    required String password,
    String? gcm,
  }) async {
    final res = await _client.post<AuthSessionResult>(
      ApiEndpoints.driverLogin,
      skipAuth: true,
      data: {
        'contact': contact.trim(),
        'password': password,
        if (gcm != null && gcm.isNotEmpty) 'gcm': gcm,
      },
      parser: (raw) => AuthSessionResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<CustomerPinStatus> getCustomerPinStatus(String contact) async {
    final res = await _client.post<CustomerPinStatus>(
      ApiEndpoints.customerPinStatus,
      skipAuth: true,
      data: {'contact': contact.trim()},
      parser: (raw) => CustomerPinStatus.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<AuthSessionResult> setupCustomerPin({
    required String contact,
    required String pin,
    String? gcm,
  }) async {
    final res = await _client.post<AuthSessionResult>(
      ApiEndpoints.customerPinSetup,
      skipAuth: true,
      data: {
        'contact': contact.trim(),
        'pin': pin.trim(),
        if (gcm != null && gcm.isNotEmpty) 'gcm': gcm,
      },
      parser: (raw) => AuthSessionResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<AuthSessionResult> loginCustomer({
    required String contact,
    required String password,
    String? gcm,
  }) async {
    final res = await _client.post<AuthSessionResult>(
      ApiEndpoints.customerLogin,
      skipAuth: true,
      data: {
        'contact': contact.trim(),
        'password': password,
        if (gcm != null && gcm.isNotEmpty) 'gcm': gcm,
      },
      parser: (raw) => AuthSessionResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<AuthSessionResult> registerVendor({
    required String name,
    required String email,
    required String contact,
    required String password,
    int? contactCode,
    int? countryId,
    int? stateId,
    int? cityId,
    String? professionType,
    int? subscriptionId,
    String? subscriptionType,
    String? refNo,
  }) async {
    final res = await _client.post<AuthSessionResult>(
      ApiEndpoints.vendorRegister,
      skipAuth: true,
      data: {
        'timezone': ?await BusinessTimezone.current(),
        'name': name.trim(),
        'email': email.trim(),
        'contact': contact.trim(),
        'password': password,
        'contactCode': ?contactCode,
        'countryId': ?countryId,
        'stateId': ?stateId,
        'cityId': ?cityId,
        if (professionType != null && professionType.isNotEmpty)
          'professionType': professionType,
        'subscriptionId': ?subscriptionId,
        'subscriptionType': ?subscriptionType,
        if (refNo != null && refNo.isNotEmpty) 'refNo': refNo,
      },
      parser: (raw) => AuthSessionResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<bool> checkAvailability({
    required AppUserRole target,
    required String field,
    required String value,
  }) async {
    final res = await _client.post<bool>(
      ApiEndpoints.checkAvailability,
      skipAuth: true,
      data: {
        'target': target.name,
        'field': field,
        'value': value.trim(),
      },
      parser: (raw) => (raw as Map<String, dynamic>)['available'] == true,
    );
    return res.data;
  }

  Future<OtpRequestResult> requestOtp({
    required AppUserRole userType,
    required String identifier,
  }) async {
    final res = await _client.post<OtpRequestResult>(
      ApiEndpoints.otpRequest,
      skipAuth: true,
      data: {
        'userType': userType.name,
        'identifier': identifier.trim(),
      },
      parser: (raw) => OtpRequestResult.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<String> verifyOtp({
    required AppUserRole userType,
    required String identifier,
    required int otp,
    required String challengeToken,
  }) async {
    final res = await _client.post<String>(
      ApiEndpoints.otpVerify,
      skipAuth: true,
      data: {
        'userType': userType.name,
        'identifier': identifier.trim(),
        'otp': otp,
        'challengeToken': challengeToken,
      },
      parser: (raw) => ((raw as Map<String, dynamic>)['resetToken'] as String?) ?? '',
    );
    return res.data;
  }

  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    await _client.post<void>(
      ApiEndpoints.passwordReset,
      skipAuth: true,
      data: {
        'resetToken': resetToken,
        'newPassword': newPassword,
      },
      parser: (_) {},
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _client.post<void>(
      ApiEndpoints.passwordChange,
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
      parser: (_) {},
    );
  }

  Future<AuthUser> getMe() async {
    final res = await _client.get<AuthUser>(
      ApiEndpoints.me,
      parser: (raw) {
        final map = raw as Map<String, dynamic>;
        final userMap = map['user'] as Map<String, dynamic>? ?? map;
        return AuthUser.fromJson(userMap);
      },
    );
    return res.data;
  }

  Future<VendorUsageSummary> getVendorUsage() async {
    final res = await _client.get<VendorUsageSummary>(
      ApiEndpoints.vendorUsage,
      parser: (raw) => VendorUsageSummary.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> logout() async {
    await _client.post<void>(
      ApiEndpoints.logout,
      parser: (_) {},
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);
