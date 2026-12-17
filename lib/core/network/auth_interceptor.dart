import 'dart:async';

import 'package:dio/dio.dart';

import '../storage/secure_storage_service.dart';
import 'api_endpoints.dart';

/// Attaches Bearer JWTs and performs single-flight `/auth/refresh` rotation on `401`.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    this.isCurrent,
    required this.storage,
    required this.retryDio,
    required this.onSessionExpired,
  });

  final bool Function()? isCurrent;
  bool get _active => isCurrent?.call() ?? true;

  DioException _cancelled(RequestOptions request) => DioException(
    requestOptions: request,
    type: DioExceptionType.cancel,
    message: 'Session changed',
  );

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (!_active) return handler.reject(_cancelled(response.requestOptions));
    handler.next(response);
  }

  final SecureStorageService storage;
  final Dio retryDio;
  final Future<void> Function() onSessionExpired;

  Completer<String?>? _refreshCompleter;

  static const Set<String> _noRefreshPaths = {
    ApiEndpoints.refresh,
    ApiEndpoints.vendorLogin,
    ApiEndpoints.driverLogin,
    ApiEndpoints.customerLogin,
    ApiEndpoints.vendorRegister,
  };

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skipAuth'] != true) {
      final token = await storage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    if (!_active) return handler.reject(_cancelled(options));
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final request = err.requestOptions;

    if (!_active) return handler.next(_cancelled(request));
    final shouldSkipRefresh =
        statusCode != 401 ||
        request.extra['_retried'] == true ||
        request.extra['skipAuth'] == true ||
        _noRefreshPaths.contains(request.path);

    if (shouldSkipRefresh) {
      return handler.next(err);
    }

    final newToken = await _refreshAccessToken();
    if (!_active) return handler.next(_cancelled(request));
    if (newToken == null || newToken.isEmpty) {
      // SessionNotifier owns both credential and profile cleanup.
      try {
        await onSessionExpired();
      } catch (error) {
        return handler.next(err.copyWith(error: error));
      }
      return handler.next(err);
    }

    request.extra['_retried'] = true;
    request.headers['Authorization'] = 'Bearer $newToken';

    try {
      final response = await retryDio.fetch<dynamic>(request);
      if (!_active) return handler.next(_cancelled(request));
      return handler.resolve(response);
    } on DioException catch (retryErr) {
      return handler.next(retryErr);
    }
  }

  Future<String?> _refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await storage.getRefreshToken();
      if (!_active || refreshToken == null || refreshToken.isEmpty) {
        completer.complete(null);
        return null;
      }

      final response = await retryDio.post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: {'refreshToken': refreshToken},
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final nextAccess = data['accessToken'] as String?;
        final nextRefresh = data['refreshToken'] as String?;
        if (_active &&
            nextAccess != null &&
            nextAccess.isNotEmpty &&
            nextRefresh != null &&
            nextRefresh.isNotEmpty) {
          await storage.saveTokens(
            accessToken: nextAccess,
            refreshToken: nextRefresh,
          );
          completer.complete(nextAccess);
          return nextAccess;
        }
      }

      completer.complete(null);
      return null;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }
}
