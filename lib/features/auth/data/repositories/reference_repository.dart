import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/storage/local_prefs_service.dart';
import '../models/geo_models.dart';

/// Fetches countries, states, cities, and subscription plans from `/api/v1/reference/*` & `/plans`.
class ReferenceRepository {
  ReferenceRepository(this._client, [this._prefs]);

  final ApiClient _client;
  final LocalPrefsService? _prefs;
  List<CountryItem>? _countriesCache;

  Future<List<CountryItem>> getCountries() async {
    if (_countriesCache != null && _countriesCache!.isNotEmpty) {
      return _countriesCache!;
    }

    final persisted = _prefs?.getCachedCountries();
    if (persisted != null && persisted.isNotEmpty) {
      final cached = persisted.map(CountryItem.fromJson).toList();
      _countriesCache = cached;
      unawaited(_refreshCountriesInBackground());
      return cached;
    }

    return _fetchAndCacheCountries();
  }

  Future<List<CountryItem>> _fetchAndCacheCountries() async {
    final res = await _client.get<List<CountryItem>>(
      ApiEndpoints.countries,
      skipAuth: true,
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => CountryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    _countriesCache = res.data;
    if (res.data.isNotEmpty) {
      await _prefs?.saveCachedCountries(
        res.data.map((c) => c.toJson()).toList(),
      );
    }
    return res.data;
  }

  Future<void> _refreshCountriesInBackground() async {
    try {
      await _fetchAndCacheCountries();
    } catch (_) {
      // Keep cached countries if background refresh fails.
    }
  }

  Future<List<StateItem>> getStates(int countryId) async {
    final res = await _client.get<List<StateItem>>(
      ApiEndpoints.states(countryId),
      skipAuth: true,
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => StateItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
  }

  Future<List<CityItem>> getCities(int stateId) async {
    final res = await _client.get<List<CityItem>>(
      ApiEndpoints.cities(stateId),
      skipAuth: true,
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => CityItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
  }

  Future<List<SubscriptionPlan>> getPlans({
    String country = 'India',
    bool includeFree = true,
  }) async {
    final res = await _client.get<List<SubscriptionPlan>>(
      ApiEndpoints.plans,
      queryParameters: {
        'country': country,
        'includeFree': includeFree,
      },
      skipAuth: true,
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => SubscriptionPlan.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
  }
}

final referenceRepositoryProvider = Provider<ReferenceRepository>(
  (ref) => ReferenceRepository(
    ref.watch(apiClientProvider),
    ref.watch(localPrefsProvider),
  ),
);
