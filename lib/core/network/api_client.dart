import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/config/app_config.dart';
import '../../app/router/session_notifier.dart';
import '../storage/secure_storage_service.dart';
import 'api_exception.dart';
import 'api_response.dart';
import 'auth_interceptor.dart';

/// Central HTTP client wrapping `Dio` with standardized envelope parsing and error mapping.
class ApiClient {
  ApiClient({required this.rawDio});

  final Dio rawDio;

  Dio get _dio => rawDio;

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool skipAuth = false,
    required T Function(Object? rawData) parser,
  }) async {
    return _execute(
      () => _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
        options: Options(extra: {'skipAuth': skipAuth}),
      ),
      parser,
    );
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool skipAuth = false,
    required T Function(Object? rawData) parser,
  }) async {
    return _execute(
      () => _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: Options(extra: {'skipAuth': skipAuth}),
      ),
      parser,
    );
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    required T Function(Object? rawData) parser,
  }) async {
    return _execute(
      () => _dio.patch<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
      ),
      parser,
    );
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    required T Function(Object? rawData) parser,
  }) async {
    return _execute(
      () => _dio.put<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
      ),
      parser,
    );
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    required T Function(Object? rawData) parser,
  }) async {
    return _execute(
      () => _dio.delete<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
      ),
      parser,
    );
  }

  Future<ApiResponse<T>> postMultipart<T>(
    String path, {
    required FormData formData,
    required T Function(Object? rawData) parser,
  }) async {
    return _execute(
      () => _dio.post<Map<String, dynamic>>(
        path,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      ),
      parser,
    );
  }

  /// Downloads binary payloads such as PDF invoices/statements or CSV exports.
  Future<Uint8List> downloadBytes(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        queryParameters: queryParameters,
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ApiResponse<T>> _execute<T>(
    Future<Response<Map<String, dynamic>>> Function() request,
    T Function(Object? rawData) parser,
  ) async {
    try {
      final response = await request();
      final body = response.data;
      if (body == null) {
        throw const ApiException(
          message: 'Empty response from server',
          type: ApiErrorType.server,
        );
      }
      return ApiResponse.fromJson(body, parser);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        type: ApiErrorType.unknown,
      );
    }
  }
}

BaseOptions _defaultDioOptions() {
  return BaseOptions(
    baseUrl: AppConfig.apiBaseUrl,
    connectTimeout: AppConfig.connectTimeout,
    receiveTimeout: AppConfig.receiveTimeout,
    headers: const {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  );
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final sessionNotifier = ref.read(sessionProvider.notifier);

  final retryDio = Dio(_defaultDioOptions());
  final mainDio = Dio(_defaultDioOptions());

  mainDio.interceptors.add(
    AuthInterceptor(
      storage: storage,
      retryDio: retryDio,
      onSessionExpired: sessionNotifier.markUnauthenticated,
    ),
  );

  return ApiClient(rawDio: mainDio);
});
