import 'dart:async';
import 'package:flutter/foundation.dart';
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
  final Map<int, List<StateItem>> _statesCache = {};
  final Map<int, List<CityItem>> _citiesCache = {};

  Future<List<CountryItem>> getCountries() async {
    if (_countriesCache != null && _countriesCache!.isNotEmpty) {
      if (kDebugMode) debugPrint('[Geo] getCountries -> memory cache (${_countriesCache!.length})');
      return _countriesCache!;
    }

    final persisted = _prefs?.getCachedCountries();
    if (persisted != null && persisted.isNotEmpty) {
      final cached = persisted.map(CountryItem.fromJson).toList();
      _countriesCache = cached;
      if (kDebugMode) debugPrint('[Geo] getCountries -> prefs cache (${cached.length})');
      unawaited(_refreshCountriesInBackground());
      return cached;
    }

    return _fetchAndCacheCountries();
  }

  Future<List<CountryItem>> _fetchAndCacheCountries() async {
    final sw = Stopwatch()..start();
    final res = await _client.get<List<CountryItem>>(
      ApiEndpoints.countries,
      skipAuth: true,
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => CountryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    sw.stop();
    if (kDebugMode) {
      debugPrint('[Geo] getCountries -> API ${sw.elapsedMilliseconds}ms (${res.data.length} items)');
    }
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
    final cached = _statesCache[countryId];
    if (cached != null) {
      if (kDebugMode) debugPrint('[Geo] getStates($countryId) -> memory cache (${cached.length})');
      return cached;
    }

    if (kDebugMode) debugPrint('[Geo] getStates($countryId) -> requesting API...');
    final sw = Stopwatch()..start();
    try {
      final res = await _client.get<List<StateItem>>(
        ApiEndpoints.states(countryId),
        skipAuth: true,
        parser: (raw) => (raw as List<dynamic>? ?? const [])
            .map((e) => StateItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
      sw.stop();
      if (kDebugMode) {
        debugPrint('[Geo] getStates($countryId) -> API ${sw.elapsedMilliseconds}ms (${res.data.length} items)');
      }
      _statesCache[countryId] = res.data;
      return res.data;
    } catch (e) {
      sw.stop();
      if (kDebugMode) {
        debugPrint('[Geo] getStates($countryId) -> ERROR after ${sw.elapsedMilliseconds}ms: $e');
      }
      rethrow;
    }
  }

  Future<List<CityItem>> getCities(int stateId) async {
    final cached = _citiesCache[stateId];
    if (cached != null) {
      if (kDebugMode) debugPrint('[Geo] getCities($stateId) -> memory cache (${cached.length})');
      return cached;
    }

    if (kDebugMode) debugPrint('[Geo] getCities($stateId) -> requesting API...');
    final sw = Stopwatch()..start();
    try {
      final res = await _client.get<List<CityItem>>(
        ApiEndpoints.cities(stateId),
        skipAuth: true,
        parser: (raw) => (raw as List<dynamic>? ?? const [])
            .map((e) => CityItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
      sw.stop();
      if (kDebugMode) {
        debugPrint('[Geo] getCities($stateId) -> API ${sw.elapsedMilliseconds}ms (${res.data.length} items)');
      }
      _citiesCache[stateId] = res.data;
      return res.data;
    } catch (e) {
      sw.stop();
      if (kDebugMode) {
        debugPrint('[Geo] getCities($stateId) -> ERROR after ${sw.elapsedMilliseconds}ms: $e');
      }
      rethrow;
    }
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
