import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/asset_models.dart';

/// Repository for `/api/v1/deposits/*` & `/api/v1/dispensers/*`.
class AssetRepository {
  AssetRepository(this._client);

  final ApiClient _client;

  Future<CustomerAssetsResponse> listDeposits({
    String? search,
    int? customerId,
    int? productId,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await _client.get<CustomerAssetsResponse>(
      ApiEndpoints.deposits,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'customerId': ?customerId,
        'productId': ?productId,
        'page': page,
        'limit': limit,
      },
      parser: (raw) =>
          CustomerAssetsResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> updateDeposit(int id, {required num deposit}) async {
    await _client.patch<Map<String, dynamic>>(
      ApiEndpoints.depositById(id),
      data: {'deposit': deposit},
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<void> returnDeposit(int id) async {
    await _client.post<Map<String, dynamic>>(
      ApiEndpoints.returnDeposit(id),
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<Uint8List> downloadDepositsPdf({
    String? search,
    int? customerId,
    int? productId,
  }) {
    return _client.downloadBytes(
      ApiEndpoints.depositsPdf,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'customerId': ?customerId,
        'productId': ?productId,
      },
    );
  }

  Future<CustomerAssetsResponse> listDispensers({
    String? search,
    int? customerId,
    int? productId,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await _client.get<CustomerAssetsResponse>(
      ApiEndpoints.dispensers,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'customerId': ?customerId,
        'productId': ?productId,
        'page': page,
        'limit': limit,
      },
      parser: (raw) =>
          CustomerAssetsResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> updateDispenser(int id, {required int dispenser}) async {
    await _client.patch<Map<String, dynamic>>(
      ApiEndpoints.dispenserById(id),
      data: {'dispenser': dispenser},
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<void> collectDispenser(int id) async {
    await _client.post<Map<String, dynamic>>(
      ApiEndpoints.collectDispenser(id),
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }
}

final assetRepositoryProvider = Provider<AssetRepository>((ref) {
  return AssetRepository(ref.watch(apiClientProvider));
});
