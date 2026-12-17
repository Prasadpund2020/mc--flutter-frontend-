import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/session_notifier.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/services/install_telemetry_service.dart';
import '../data/models/auth_models.dart';
import '../data/models/geo_models.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/reference_repository.dart';

/// Cascading reference providers for Country -> State -> City & Plans.
final countriesProvider = FutureProvider<List<CountryItem>>((ref) {
  return ref.watch(referenceRepositoryProvider).getCountries();
});

final statesByCountryProvider = FutureProvider.family<List<StateItem>, int>((
  ref,
  countryId,
) {
  return ref.watch(referenceRepositoryProvider).getStates(countryId);
});

final citiesByStateProvider = FutureProvider.family<List<CityItem>, int>((
  ref,
  stateId,
) {
  return ref.watch(referenceRepositoryProvider).getCities(stateId);
});

final plansByCountryProvider =
    FutureProvider.family<List<SubscriptionPlan>, String>((ref, country) {
      return ref.watch(referenceRepositoryProvider).getPlans(country: country);
    });

/// Controller handling Vendor/Driver/Customer login, registration, OTP reset & password updates.
class AuthController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> _establishAndLinkSession({
    required AuthSessionResult session,
    required bool rememberMe,
  }) async {
    await ref
        .read(sessionProvider.notifier)
        .establishSession(session: session, rememberMe: rememberMe);
    await ref
        .read(installTelemetryServiceProvider)
        .linkSessionIfNeeded(ref.read(sessionProvider));
  }

  Future<bool> loginVendor({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    return _run(() async {
      final session = await _repo.loginVendor(
        identifier: identifier,
        password: password,
      );
      await _establishAndLinkSession(session: session, rememberMe: rememberMe);
      await refreshVendorUsageSilently();
    });
  }

  Future<bool> loginDriver({
    required String contact,
    required String password,
    required bool rememberMe,
  }) async {
    return _run(() async {
      final session = await _repo.loginDriver(
        contact: contact,
        password: password,
      );
      await _establishAndLinkSession(session: session, rememberMe: rememberMe);
      await refreshVendorUsageSilently();
    });
  }

  Future<CustomerPinStatus?> checkCustomerPinStatus(String contact) async {
    state = const AsyncLoading();
    try {
      final status = await _repo.getCustomerPinStatus(contact);
      state = const AsyncData(null);
      return status;
    } catch (err, st) {
      state = AsyncError(err, st);
      return null;
    }
  }

  Future<bool> loginCustomer({
    required String contact,
    required String password,
    required bool rememberMe,
  }) async {
    return _run(() async {
      final session = await _repo.loginCustomer(
        contact: contact,
        password: password,
      );
      await _establishAndLinkSession(session: session, rememberMe: rememberMe);
    });
  }

  Future<bool> setupCustomerPin({
    required String contact,
    required String pin,
    required bool rememberMe,
  }) async {
    return _run(() async {
      final session = await _repo.setupCustomerPin(contact: contact, pin: pin);
      await _establishAndLinkSession(session: session, rememberMe: rememberMe);
    });
  }

  Future<bool> registerVendor({
    required String name,
    required String email,
    required String contact,
    required String password,
    int? contactCode,
    int? countryId,
    int? stateId,
    int? cityId,
    String professionType = 'water',
    int? subscriptionId,
    String? subscriptionType,
    String? refNo,
  }) async {
    return _run(() async {
      final session = await _repo.registerVendor(
        name: name,
        email: email,
        contact: contact,
        password: password,
        contactCode: contactCode,
        countryId: countryId,
        stateId: stateId,
        cityId: cityId,
        professionType: professionType,
        subscriptionId: subscriptionId,
        subscriptionType: subscriptionType,
        refNo: refNo,
      );
      await _establishAndLinkSession(session: session, rememberMe: true);
      await refreshVendorUsageSilently();
    });
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _run(
      () => _repo.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
  }

  Future<void> logout() async {
    final key = ref.read(sessionKeyProvider);
    try {
      await _repo.logout();
    } catch (_) {
      // Clear local session even if token was already expired or offline.
    } finally {
      if (ref.mounted && ref.read(sessionKeyProvider) == key) {
        await ref.read(sessionProvider.notifier).markUnauthenticated();
      }
    }
  }

  Future<void> refreshVendorUsageSilently() async {
    final role = ref.read(sessionProvider).role;
    if (role == AppUserRole.customer) return;
    try {
      final key = ref.read(sessionKeyProvider);
      final usage = await _repo.getVendorUsage();
      if (!ref.mounted || key != ref.read(sessionKeyProvider)) return;
      ref.read(sessionProvider.notifier).updateUsage(usage);
    } catch (_) {
      // Non-fatal; drawer falls back to 0 badges.
    }
  }

  Future<bool> _run(Future<void> Function() task) async {
    state = const AsyncLoading();
    try {
      await task();
      state = const AsyncData(null);
      return true;
    } catch (err, st) {
      state = AsyncError(err, st);
      return false;
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);

/// Helper to extract a friendly message from Riverpod `AsyncError`s.
String extractErrorMessage(Object error) {
  if (error is ApiException) return error.message;
  return error.toString();
}
