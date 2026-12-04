import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/router/session_notifier.dart';
import '../../auth/data/models/auth_models.dart';
import '../../auth/data/repositories/auth_repository.dart';
import '../data/models/vendor_profile_models.dart';
import '../data/repositories/vendor_settings_repository.dart';

final vendorProfileProvider = FutureProvider<VendorProfile>((ref) {
  return ref.watch(vendorSettingsRepositoryProvider).getProfile();
});

final vendorUsageDetailProvider = FutureProvider<VendorUsageSummary>((ref) {
  return ref.watch(authRepositoryProvider).getVendorUsage();
});

final stockSettingProvider = FutureProvider<bool>((ref) {
  return ref.watch(vendorSettingsRepositoryProvider).getStockSetting();
});

final tutorialsProvider = FutureProvider<List<TutorialItem>>((ref) {
  return ref.watch(vendorSettingsRepositoryProvider).getTutorials();
});

class VendorSettingsController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  VendorSettingsRepository get _repo =>
      ref.read(vendorSettingsRepositoryProvider);

  Future<VendorProfile?> updateProfile({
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
    state = const AsyncLoading();
    try {
      final updated = await _repo.updateProfile(
        name: name,
        email: email,
        contact: contact,
        contactCode: contactCode,
        countryId: countryId,
        stateId: stateId,
        cityId: cityId,
        location: location,
        defaultRate: defaultRate,
        gst: gst,
        upid: upid,
        bankname: bankname,
        accno: accno,
        ifsc: ifsc,
        branchName: branchName,
      );
      ref.invalidate(vendorProfileProvider);
      final currentUser = ref.read(sessionProvider).user;
      if (currentUser != null) {
        ref.read(sessionProvider.notifier).updateUser(
              AuthUser(
                role: currentUser.role,
                name: updated.name,
                id: currentUser.id,
                vendorId: updated.vendorId,
                email: updated.email,
                contact: updated.contact,
                contactCode: updated.contactCode,
                logo: updated.logo,
                subscriptionType: updated.plan.subscriptionType,
                endDate: updated.plan.endDate,
              ),
            );
      }
      state = const AsyncData(null);
      return updated;
    } catch (err, st) {
      state = AsyncError(err, st);
      return null;
    }
  }

  Future<VendorProfile?> uploadLogo({
    required Uint8List bytes,
    required String filename,
  }) async {
    state = const AsyncLoading();
    try {
      final updated = await _repo.uploadLogo(bytes: bytes, filename: filename);
      ref.invalidate(vendorProfileProvider);
      state = const AsyncData(null);
      return updated;
    } catch (err, st) {
      state = AsyncError(err, st);
      return null;
    }
  }

  Future<VendorProfile?> removeLogo() async {
    state = const AsyncLoading();
    try {
      final updated = await _repo.removeLogo();
      ref.invalidate(vendorProfileProvider);
      state = const AsyncData(null);
      return updated;
    } catch (err, st) {
      state = AsyncError(err, st);
      return null;
    }
  }

  Future<bool?> toggleStockSetting(bool enabled) async {
    state = const AsyncLoading();
    try {
      final result = await _repo.updateStockSetting(enabled);
      ref.invalidate(stockSettingProvider);
      ref.invalidate(vendorProfileProvider);
      state = const AsyncData(null);
      return result;
    } catch (err, st) {
      state = AsyncError(err, st);
      return null;
    }
  }

  Future<bool> submitHelpQuery({
    required String name,
    required String mobile,
    required String email,
    required String topic,
    required String message,
  }) async {
    state = const AsyncLoading();
    try {
      await _repo.submitHelpQuery(
        name: name,
        mobile: mobile,
        email: email,
        topic: topic,
        message: message,
      );
      state = const AsyncData(null);
      return true;
    } catch (err, st) {
      state = AsyncError(err, st);
      return false;
    }
  }
}

final vendorSettingsControllerProvider =
    NotifierProvider<VendorSettingsController, AsyncValue<void>>(
  VendorSettingsController.new,
);
