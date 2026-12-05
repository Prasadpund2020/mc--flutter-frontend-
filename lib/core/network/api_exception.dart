import 'dart:convert';
import 'package:dio/dio.dart';

enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  validation,
  rateLimited,
  server,
  unknown,
}

/// Typed exception mapped from `DioException` and backend `{ success: false, error }`.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.type,
    this.statusCode,
    this.details,
  });

  final String message;
  final ApiErrorType type;
  final int? statusCode;
  final dynamic details;

  factory ApiException.fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message: 'Request timed out. Please check your connection and try again.',
          type: ApiErrorType.timeout,
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message: 'Unable to reach server. Please check your internet connection.',
          type: ApiErrorType.network,
        );
      case DioExceptionType.cancel:
        return const ApiException(
          message: 'Request was cancelled.',
          type: ApiErrorType.unknown,
        );
      case DioExceptionType.badResponse:
        return _fromResponse(error.response);
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return ApiException(
          message: error.message ?? 'An unexpected network error occurred.',
          type: ApiErrorType.unknown,
        );
    }
  }

  static ApiException _fromResponse(Response<dynamic>? response) {
    final status = response?.statusCode;
    dynamic data = response?.data;

    if (data is List<int>) {
      try {
        final decoded = jsonDecode(utf8.decode(data, allowMalformed: true));
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {
        // Non-JSON error bytes; keep default message.
      }
    } else if (data is String && data.trimLeft().startsWith('{')) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {
        // Non-JSON string; keep default message.
      }
    }

    String serverMessage = 'Something went wrong. Please try again.';
    dynamic details;

    if (data is Map<String, dynamic>) {
      final errObj = data['error'];
      if (errObj is Map<String, dynamic>) {
        if (errObj['message'] is String && (errObj['message'] as String).isNotEmpty) {
          serverMessage = errObj['message'] as String;
        }
        details = errObj['details'];
      } else if (data['message'] is String && (data['message'] as String).isNotEmpty) {
        serverMessage = data['message'] as String;
      }
    }

    final type = switch (status) {
      400 || 422 => ApiErrorType.validation,
      401 => ApiErrorType.unauthorized,
      403 => ApiErrorType.forbidden,
      404 => ApiErrorType.notFound,
      429 => ApiErrorType.rateLimited,
      final code when code != null && code >= 500 => ApiErrorType.server,
      _ => ApiErrorType.unknown,
    };

    return ApiException(
      message: serverMessage,
      type: type,
      statusCode: status,
      details: details,
    );
  }

  @override
  String toString() => 'ApiException($type, $statusCode): $message';
}
