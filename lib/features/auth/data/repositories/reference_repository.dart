import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/geo_models.dart';

/// Fetches countries, states, cities, and subscription plans from `/api/v1/reference/*` & `/plans`.
class ReferenceRepository {
  ReferenceRepository(this._client);

  final ApiClient _client;

  Future<List<CountryItem>> getCountries() async {
    final res = await _client.get<List<CountryItem>>(
      ApiEndpoints.countries,
      skipAuth: true,
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => CountryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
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
  (ref) => ReferenceRepository(ref.watch(apiClientProvider)),
);
