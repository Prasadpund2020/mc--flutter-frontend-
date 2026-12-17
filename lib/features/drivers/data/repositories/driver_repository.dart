import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/driver_models.dart';

/// Repository for `/api/v1/drivers/*` endpoints.
class DriverRepository {
  DriverRepository(this._client);

  final ApiClient _client;

  Future<List<DirectReceipt>> directReceipts() async {
    final response = await _client.get<List<DirectReceipt>>(
      ApiEndpoints.directReceipts,
      parser: (data) => (data as List).map((e) =>
          DirectReceipt.fromJson(e as Map<String, dynamic>)).toList(),
    );
    return response.data;
  }

  Future<void> decideReceipt(int id, bool verified) async {
    await _client.post<void>('${ApiEndpoints.directReceipts}/$id',
      data: {'decision': verified ? 'verified' : 'rejected'},
      parser: (_) {},
    );
  }

  Future<List<DriverItem>> listDrivers() async {
    final res = await _client.get<List<DriverItem>>(
      ApiEndpoints.drivers,
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => DriverItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
  }

  Future<DriverItem> createDriver({
    required String name,
    required String contact,
    int? contactCode,
    String? email,
    String? address,
    String? password,
  }) async {
    final res = await _client.post<DriverItem>(
      ApiEndpoints.drivers,
      data: {
        'name': name.trim(),
        'contact': contact.trim(),
        'contactCode': ?contactCode,
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        if (password != null && password.trim().isNotEmpty)
          'password': password.trim(),
      },
      parser: (raw) => DriverItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<DriverItem> updateDriver(
    int id, {
    String? name,
    String? contact,
    String? email,
    String? address,
  }) async {
    final res = await _client.patch<DriverItem>(
      ApiEndpoints.driverById(id),
      data: {
        'name': ?name?.trim(),
        'contact': ?contact?.trim(),
        'email': ?email?.trim(),
        'address': ?address?.trim(),
      },
      parser: (raw) => DriverItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> updateStatus({
    required int driverId,
    required String status, // 'active' | 'suspend'
  }) async {
    await _client.patch<void>(
      ApiEndpoints.driverStatus(driverId),
      data: {'status': status},
      parser: (_) {},
    );
  }

  Future<({List<DriverCollectionBucket> drivers, num grandTotal})>
      getAllCollections({List<int>? driverIds}) async {
    final res = await _client.get<Map<String, dynamic>>(
      ApiEndpoints.allDriverCollections,
      queryParameters: (driverIds != null && driverIds.isNotEmpty)
          ? {'driverIds': driverIds.join(',')}
          : null,
      parser: (raw) => raw as Map<String, dynamic>,
    );
    final buckets = (res.data['drivers'] as List<dynamic>? ?? const [])
        .map((e) => DriverCollectionBucket.fromJson(e as Map<String, dynamic>))
        .toList();
    return (
      drivers: buckets,
      grandTotal: (res.data['grandTotal'] as num?) ?? 0,
    );
  }

  Future<({List<DriverCollectionBucket> drivers, num grandTotal})>
      getCollections(int driverId) async {
    final res = await _client.get<Map<String, dynamic>>(
      ApiEndpoints.driverCollections(driverId),
      parser: (raw) => raw as Map<String, dynamic>,
    );
    final buckets = (res.data['drivers'] as List<dynamic>? ?? const [])
        .map((e) => DriverCollectionBucket.fromJson(e as Map<String, dynamic>))
        .toList();
    return (
      drivers: buckets,
      grandTotal: (res.data['grandTotal'] as num?) ?? 0,
    );
  }

  Future<int> markCollectionsCollected(List<int> paymentIds) async {
    final res = await _client.post<int>(
      ApiEndpoints.markDriverCollections,
      data: {'paymentIds': paymentIds},
      parser: (raw) =>
          ((raw as Map<String, dynamic>)['updatedCount'] as num?)?.toInt() ?? 0,
    );
    return res.data;
  }

  Future<DriverPayoutLedger> listPayouts(int driverId) async {
    final res = await _client.get<DriverPayoutLedger>(
      ApiEndpoints.driverPayouts(driverId),
      parser: (raw) => DriverPayoutLedger.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> createPayout({
    required int driverId,
    required int amount,
    String? date,
    String paymentMode = 'Cash',
    String? paymentText,
  }) async {
    await _client.post<void>(
      ApiEndpoints.driverPayouts(driverId),
      data: {
        'amount': amount,
        'date': ?date,
        'paymentMode': paymentMode,
        'paymentText': ?paymentText?.trim(),
      },
      parser: (_) {},
    );
  }

  Future<void> updatePayout({
    required int driverId,
    required int payoutId,
    int? amount,
    String? date,
    String? paymentMode,
    String? paymentText,
  }) async {
    await _client.patch<void>(
      ApiEndpoints.driverPayoutEntry(driverId, payoutId),
      data: {
        'amount': ?amount,
        'date': ?date,
        'paymentMode': ?paymentMode,
        'paymentText': ?paymentText?.trim(),
      },
      parser: (_) {},
    );
  }

  Future<void> deletePayout({
    required int driverId,
    required int payoutId,
  }) async {
    await _client.delete<void>(
      ApiEndpoints.driverPayoutEntry(driverId, payoutId),
      parser: (_) {},
    );
  }
}

final driverRepositoryProvider = Provider<DriverRepository>(
  (ref) => DriverRepository(ref.watch(apiClientProvider)),
);
