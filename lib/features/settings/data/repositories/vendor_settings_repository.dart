import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/vendor_profile_models.dart';

/// Repository for Vendor Profile, Logo Upload, Stock Setting, Tutorials & Support.
class VendorSettingsRepository {
  VendorSettingsRepository(this._client);

  final ApiClient _client;

  Future<VendorProfile> getProfile() async {
    final res = await _client.get<VendorProfile>(
      ApiEndpoints.vendorProfile,
      parser: (raw) => VendorProfile.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<VendorProfile> updateProfile({
    String? name,
    String? email,
    String? contact,
    int? contactCode,
    int? countryId,
    int? stateId,
    int? cityId,
    String? location,
    int? defaultRate,
    String? gst,
    String? upid,
    String? bankname,
    String? accno,
    String? ifsc,
    String? branchName,
  }) async {
    final res = await _client.patch<VendorProfile>(
      ApiEndpoints.vendorProfile,
      data: {
        'name': ?name,
        'email': ?email,
        'contact': ?contact,
        'contactCode': ?contactCode,
        'countryId': ?countryId,
        'stateId': ?stateId,
        'cityId': ?cityId,
        'location': ?location,
        'defaultRate': ?defaultRate,
        'gst': ?gst,
        'upid': ?upid,
        'bankname': ?bankname,
        'accno': ?accno,
        'ifsc': ?ifsc,
        'branchName': ?branchName,
      },
      parser: (raw) => VendorProfile.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<VendorProfile> uploadLogo({
    required Uint8List bytes,
    required String filename,
  }) async {
    final formData = FormData.fromMap({
      'logo': MultipartFile.fromBytes(
        bytes,
        filename: filename,
      ),
    });

    final res = await _client.postMultipart<VendorProfile>(
      ApiEndpoints.vendorLogo,
      formData: formData,
      parser: (raw) => VendorProfile.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<VendorProfile> removeLogo() async {
    final res = await _client.delete<VendorProfile>(
      ApiEndpoints.vendorLogo,
      parser: (raw) => VendorProfile.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<bool> getStockSetting() async {
    final res = await _client.get<bool>(
      ApiEndpoints.vendorStockSetting,
      parser: (raw) => (raw as Map<String, dynamic>)['checkStock'] == true,
    );
    return res.data;
  }

  Future<bool> updateStockSetting(bool enabled) async {
    final res = await _client.patch<bool>(
      ApiEndpoints.vendorStockSetting,
      data: {'checkStock': enabled},
      parser: (raw) => (raw as Map<String, dynamic>)['checkStock'] == true,
    );
    return res.data;
  }

  Future<List<TutorialItem>> getTutorials() async {
    final res = await _client.get<List<TutorialItem>>(
      ApiEndpoints.tutorials,
      skipAuth: true,
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => TutorialItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
  }

  Future<void> submitHelpQuery({
    required String name,
    required String mobile,
    required String email,
    required String topic,
    required String message,
  }) async {
    await _client.post<void>(
      ApiEndpoints.publicHelp,
      skipAuth: true,
      data: {
        'name': name.trim(),
        'mobile': mobile.trim(),
        'email': email.trim(),
        'topic': topic.trim(),
        'message': message.trim(),
      },
      parser: (_) {},
    );
  }
}

final vendorSettingsRepositoryProvider = Provider<VendorSettingsRepository>(
  (ref) => VendorSettingsRepository(ref.watch(apiClientProvider)),
);
