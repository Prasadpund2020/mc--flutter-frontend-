import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/network/api_endpoints.dart';
import 'package:monthly_cards/core/network/api_exception.dart';
import 'package:monthly_cards/core/network/api_response.dart';
import 'package:monthly_cards/core/network/auth_interceptor.dart';
import 'package:monthly_cards/core/storage/secure_storage_service.dart';

class _InMemorySecureStorage extends SecureStorageService {
  _InMemorySecureStorage({this.access, this.refresh})
      : super(storage: const FlutterSecureStorage());

  String? access;
  String? refresh;
  bool cleared = false;

  @override
  Future<String?> getAccessToken() async => access;

  @override
  Future<String?> getRefreshToken() async => refresh;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<void> clearTokens() async {
    access = null;
    refresh = null;
    cleared = true;
  }
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _jsonBody(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('ApiResponse & ApiException', () {
    test('parses standardized success envelope and pagination meta', () {
      final parsed = ApiResponse<List<String>>.fromJson(
        {
          'success': true,
          'data': ['a', 'b'],
          'meta': {'total': 2, 'page': 1, 'limit': 20, 'totalPages': 1},
        },
        (raw) => (raw as List<dynamic>).cast<String>(),
      );

      expect(parsed.success, isTrue);
      expect(parsed.data, ['a', 'b']);
      expect(parsed.meta?.total, 2);
    });

    test('maps backend error payload cleanly', () {
      final dioErr = DioException(
        requestOptions: RequestOptions(path: '/customers'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/customers'),
          statusCode: 401,
          data: {
            'success': false,
            'error': {'message': 'Invalid username or password'},
          },
        ),
      );

      final ex = ApiException.fromDioException(dioErr);
      expect(ex.type, ApiErrorType.unauthorized);
      expect(ex.statusCode, 401);
      expect(ex.message, 'Invalid username or password');
    });
  });

  group('AuthInterceptor', () {
    test('refreshes expired token on 401 and retries original request', () async {
      final storage = _InMemorySecureStorage(
        access: 'expired-access',
        refresh: 'valid-refresh',
      );
      var expiredCalled = false;
      var refreshCalls = 0;

      final retryDio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      retryDio.httpClientAdapter = _StubAdapter((options) async {
        if (options.path == ApiEndpoints.refresh) {
          refreshCalls++;
          return _jsonBody(
            {
              'success': true,
              'data': {
                'accessToken': 'fresh-access',
                'refreshToken': 'fresh-refresh',
              },
            },
            200,
          );
        }
        expect(options.headers['Authorization'], 'Bearer fresh-access');
        return _jsonBody({'success': true, 'data': {'ok': true}}, 200);
      });

      final mainDio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      mainDio.httpClientAdapter = _StubAdapter((options) async {
        expect(options.headers['Authorization'], 'Bearer expired-access');
        return _jsonBody(
          {
            'success': false,
            'error': {'message': 'Expired'},
          },
          401,
        );
      });
      mainDio.interceptors.add(
        AuthInterceptor(
          storage: storage,
          retryDio: retryDio,
          onSessionExpired: () => expiredCalled = true,
        ),
      );

      final response = await mainDio.get<Map<String, dynamic>>('/customers');
      expect(response.statusCode, 200);
      expect(response.data?['data'], {'ok': true});
      expect(refreshCalls, 1);
      expect(expiredCalled, isFalse);
      expect(await storage.getAccessToken(), 'fresh-access');
      expect(await storage.getRefreshToken(), 'fresh-refresh');
    });

    test('clears tokens and triggers session expiry when refresh fails', () async {
      final storage = _InMemorySecureStorage(
        access: 'expired-access',
        refresh: 'bad-refresh',
      );
      var expiredCalled = false;

      final retryDio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      retryDio.httpClientAdapter = _StubAdapter(
        (_) async => _jsonBody({'success': false, 'error': {'message': 'Invalid'}}, 401),
      );

      final mainDio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      mainDio.httpClientAdapter = _StubAdapter(
        (_) async => _jsonBody({'success': false, 'error': {'message': 'Expired'}}, 401),
      );
      mainDio.interceptors.add(
        AuthInterceptor(
          storage: storage,
          retryDio: retryDio,
          onSessionExpired: () => expiredCalled = true,
        ),
      );

      await expectLater(
        () => mainDio.get<Map<String, dynamic>>('/customers'),
        throwsA(isA<DioException>()),
      );
      expect(storage.cleared, isTrue);
      expect(expiredCalled, isTrue);
    });
  });
}
