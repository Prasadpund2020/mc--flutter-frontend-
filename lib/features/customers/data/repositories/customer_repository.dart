import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../models/customer_models.dart';

/// Repository for `/api/v1/customers/*` and `/api/v1/qr/vendor/poster.pdf`.
class CustomerRepository {
  CustomerRepository(this._client);

  final ApiClient _client;

  Future<({List<CustomerItem> items, PaginationMeta? meta})> listCustomers({
    int page = 1,
    int perPage = 50,
    String search = '',
    String eventCustomer = 'no', // 'yes' | 'no' | 'all'
    String status = 'active', // 'active' | 'suspend' | 'all'
  }) async {
    final res = await _client.get<List<CustomerItem>>(
      ApiEndpoints.customers,
      queryParameters: {
        'page': page,
        'perPage': perPage,
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'eventCustomer': eventCustomer,
        'status': status,
      },
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => CustomerItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return (items: res.data, meta: res.meta);
  }

  Future<List<CustomerItem>> listInactiveCustomers({
    int page = 1,
    int perPage = 50,
    int days = 20,
    String eventCustomer = 'no',
  }) async {
    final res = await _client.get<List<CustomerItem>>(
      ApiEndpoints.inactiveCustomers,
      queryParameters: {
        'page': page,
        'perPage': perPage,
        'days': days,
        'eventCustomer': eventCustomer,
      },
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) => CustomerItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
  }

  Future<CustomerItem> getCustomer(int id) async {
    final res = await _client.get<CustomerItem>(
      ApiEndpoints.customerById(id),
      parser: (raw) => CustomerItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<CustomerItem> createCustomer({
    required String name,
    required String contact,
    int? contactCode,
    String? email,
    String? address,
    int? cityId,
    num? rate,
    int? dueAmount,
    int? balanceCan,
    int? dispenser,
    num? deposit,
    bool eventCustomer = false,
    String? gst,
    int? routeId,
    int? productId,
  }) async {
    final res = await _client.post<CustomerItem>(
      ApiEndpoints.customers,
      data: {
        'name': name.trim(),
        'contact': contact.trim(),
        'contactCode': ?contactCode,
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        'cityId': ?cityId,
        'rate': ?rate,
        'dueAmount': ?dueAmount,
        'balanceCan': ?balanceCan,
        'dispenser': ?dispenser,
        'deposit': ?deposit,
        'eventCustomer': eventCustomer,
        if (gst != null && gst.trim().isNotEmpty) 'gst': gst.trim(),
        'routeId': ?routeId,
        'productId': ?productId,
      },
      parser: (raw) => CustomerItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<CustomerItem> updateCustomer(
    int id, {
    String? name,
    String? contact,
    int? contactCode,
    String? email,
    String? address,
    int? cityId,
    num? rate,
    int? dueAmount,
    int? balanceCan,
    int? dispenser,
    bool? eventCustomer,
    String? gst,
  }) async {
    final res = await _client.patch<CustomerItem>(
      ApiEndpoints.customerById(id),
      data: {
        'name': ?name?.trim(),
        'contact': ?contact?.trim(),
        'contactCode': ?contactCode,
        'email': ?email?.trim(),
        'address': ?address?.trim(),
        'cityId': ?cityId,
        'rate': ?rate,
        'dueAmount': ?dueAmount,
        'balanceCan': ?balanceCan,
        'dispenser': ?dispenser,
        'eventCustomer': ?eventCustomer,
        'gst': ?gst?.trim(),
      },
      parser: (raw) => CustomerItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> updateStatus({
    required int customerId,
    required String status, // 'active' | 'suspend' | 'removed'
  }) async {
    await _client.patch<void>(
      ApiEndpoints.customerStatus(customerId),
      data: {'status': status},
      parser: (_) {},
    );
  }

  Future<void> moveCustomerPosition(
    int customerId, {
    required int position,
  }) async {
    await _client.patch<void>(
      ApiEndpoints.customerPosition(customerId),
      data: {'position': position},
      parser: (_) {},
    );
  }

  Future<CustomerQrData> getCustomerQr(int customerId) async {
    final res = await _client.get<CustomerQrData>(
      ApiEndpoints.customerQr(customerId),
      parser: (raw) => CustomerQrData.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<List<CustomerProductAssignment>> getCustomerProducts(
    int customerId,
  ) async {
    final res = await _client.get<List<CustomerProductAssignment>>(
      ApiEndpoints.customerProducts(customerId),
      parser: (raw) => (raw as List<dynamic>? ?? const [])
          .map((e) =>
              CustomerProductAssignment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return res.data;
  }

  Future<CustomerProductAssignment> assignCustomerProduct({
    required int customerId,
    required int productId,
    num? rate,
    num? deposit,
    int? dispenser,
    int? balance,
    bool defaultProduct = false,
  }) async {
    final res = await _client.post<CustomerProductAssignment>(
      ApiEndpoints.customerProducts(customerId),
      data: {
        'productId': productId,
        'rate': ?rate,
        'deposit': ?deposit,
        'dispenser': ?dispenser,
        'balance': ?balance,
        'defaultProduct': defaultProduct,
      },
      parser: (raw) =>
          CustomerProductAssignment.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<void> removeCustomerProduct({
    required int customerId,
    required int assignmentId,
  }) async {
    await _client.delete<void>(
      ApiEndpoints.customerProductAssignment(customerId, assignmentId),
      parser: (_) {},
    );
  }

  Future<Uint8List> exportCustomersCsv() =>
      _client.downloadBytes(ApiEndpoints.exportCustomers);

  Future<Uint8List> downloadVendorQrPosterPdf() =>
      _client.downloadBytes(ApiEndpoints.vendorQrPosterPdf);
}

final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => CustomerRepository(ref.watch(apiClientProvider)),
);
