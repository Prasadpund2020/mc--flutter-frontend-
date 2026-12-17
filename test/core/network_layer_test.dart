import 'operation_store.dart';

import 'package:monthly_cards/core/services/pending_save.dart';
import 'package:monthly_cards/features/expenses/providers/expense_providers.dart';
import 'package:monthly_cards/features/cards/providers/card_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:monthly_cards/core/storage/local_prefs_service.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monthly_cards/app/router/session_notifier.dart';
import 'package:monthly_cards/core/network/api_client.dart';
import 'package:monthly_cards/features/dashboard/providers/dashboard_providers.dart';
import 'package:monthly_cards/features/payments/providers/payment_providers.dart';
import 'package:monthly_cards/features/reports/providers/report_providers.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/network/api_endpoints.dart';
import 'package:monthly_cards/core/network/api_exception.dart';
import 'package:monthly_cards/core/network/api_response.dart';
import 'package:monthly_cards/core/network/auth_interceptor.dart';
import 'package:monthly_cards/core/storage/secure_storage_service.dart';

class _InMemorySecureStorage extends MemoryOperationStore {
  _InMemorySecureStorage({this.access, this.refresh});

  String? access;
  String? refresh;
  bool cleared = false;
  int clearCount = 0;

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
    clearCount++;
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
  ) => handler(options);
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
  test('lost response is reconciled without another POST', () async {
    final store = MemoryOperationStore();
    final dio = Dio();
    final methods = <String>[];
    dio.httpClientAdapter = _StubAdapter((options) async {
      methods.add(options.method);
      if (options.method == 'POST') {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      }
      return _jsonBody({
        'success': true,
        'data': {
          'result': {
            'payment': {'paymentId': 7},
          },
        },
      }, 200);
    });
    final queue = PendingSave(ApiClient(rawDio: dio), store, 'vendor1', (_) {});
    final result = await queue.submit({
      'payment': {'amount': 500},
    });
    expect(result['payment']['paymentId'], 7);
    expect(methods, ['POST', 'GET']);
    expect(store.pending, isEmpty);
  });

  test(
    'a vendor review request completes the save without a posted payment',
    () async {
      final store = MemoryOperationStore();
      final dio = Dio();
      dio.httpClientAdapter = _StubAdapter(
        (options) async => _jsonBody({
          'success': true,
          'data': {
            'result': {
              'payment': {'requestId': 23, 'status': 'pending'},
              'card': {'cardId': 45},
            },
          },
        }, 200),
      );
      final queue = PendingSave(
        ApiClient(rawDio: dio),
        store,
        'driver',
        (_) {},
      );
      final result = await queue.submit({
        'payment': {'recipient': 'vendor', 'amount': 20},
        'card': {'purchaseCan': 1},
      });
      expect(result['payment']['requestId'], 23);
      expect(store.pending, isEmpty);
    },
  );

  test('restart, account switch and explicit retry preserve the original save ID and payload', () async {
    final store = MemoryOperationStore();
    final dio = Dio();
    final sent = <RequestOptions>[];
    var online = false;
    dio.httpClientAdapter = _StubAdapter((options) async {
      if (options.method == 'POST') sent.add(options);
      if (!online) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      }
      if (options.method == 'GET') {
        return _jsonBody({
          'success': true,
          'data': {'result': null},
        }, 200);
      }
      return _jsonBody({
        'success': true,
        'data': {
          'result': {
            'card': {'cardId': 6},
            'payment': {'paymentId': 9},
          },
        },
      }, 200);
    });
    final client = ApiClient(rawDio: dio);
    var recoveries = 0;
    PendingSave open(String key) =>
        PendingSave(client, store, key, (_) => recoveries++);
    final first = open('vendorA');
    final body = {
      'card': {'purchaseCan': 2},
      'payment': {'amount': 20},
    };
    await expectLater(first.submit(body), throwsA(isA<SavePending>()));
    first.dispose();
    final other = open('vendorB');
    await other.recover();
    expect(other.value, isNull);
    online = true;
    final restarted = open('vendorA');
    await restarted.recover();
    expect(restarted.value?.phase, SavePhase.pending);
    expect(sent.length, 1);
    await expectLater(
      restarted.submit(body),
      throwsA(
        isA<SavePending>().having((e) => e.submitted, 'submitted', false),
      ),
    );
    expect(sent.length, 1);
    await Future.wait([
      restarted.recover(retry: true),
      restarted.recover(retry: true),
    ]);
    expect(sent.length, 2);
    expect(sent.first.path, sent.last.path);
    expect(sent.first.data, sent.last.data);
    expect(recoveries, 1);
    expect(store.pending, isEmpty);
    await restarted.submit(body);
    expect(sent.last.path, isNot(sent.first.path));
  });

  test(
    'expiry and repeated logout leave public auth requests usable',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = _InMemorySecureStorage(access: 'expired');
      final container = ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          secureStorageProvider.overrideWithValue(storage),
        ],
      );
      final session = container.read(sessionProvider.notifier);
      session.markAuthenticated(role: AppUserRole.vendor);
      final oldClient = container.read(apiClientProvider).rawDio;
      oldClient.httpClientAdapter = _StubAdapter(
        (_) async => _jsonBody({}, 401),
      );
      await expectLater(
        oldClient.get('/customers'),
        throwsA(isA<DioException>()),
      );
      expect(container.read(sessionProvider).isAuthenticated, isFalse);
      final publicClient = container.read(apiClientProvider).rawDio;
      await session.markUnauthenticated();
      expect(storage.clearCount, 1);
      expect(container.read(apiClientProvider).rawDio, same(publicClient));
      final sent = <String>[];
      publicClient.httpClientAdapter = _StubAdapter((options) async {
        expect(options.headers.containsKey('Authorization'), isFalse);
        sent.add(options.path);
        return _jsonBody({'success': true}, 200);
      });
      const paths = [
        ApiEndpoints.vendorLogin,
        ApiEndpoints.driverLogin,
        ApiEndpoints.customerLogin,
        ApiEndpoints.vendorRegister,
      ];
      for (final path in paths) {
        await publicClient.post(
          path,
          options: Options(extra: {'skipAuth': true}),
        );
      }
      expect(sent, paths);
      session.markAuthenticated(role: AppUserRole.driver);
      await Future.wait([
        session.markUnauthenticated(),
        session.markUnauthenticated(),
      ]);
      expect(storage.clearCount, 2);
    },
  );

  test(
    'same dashboard query starts fresh after logout and vendor login',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = _InMemorySecureStorage(access: 'A');
      final container = ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          secureStorageProvider.overrideWithValue(storage),
        ],
      );
      final session = container.read(sessionProvider.notifier);
      final query = vendorDashboardProvider(const DashboardRangeQuery());
      void stubDashboard() {
        container
            .read(apiClientProvider)
            .rawDio
            .httpClientAdapter = _StubAdapter((options) async {
          return _jsonBody({
            'success': true,
            'data': {'currency': options.headers['Authorization']},
          }, 200);
        });
      }

      session.markAuthenticated(role: AppUserRole.vendor);
      stubDashboard();
      final a = container.listen(query, (_, _) {});
      expect((await container.read(query.future)).currency, 'Bearer A');
      a.close();
      await session.markUnauthenticated();
      expect(storage.cleared, isTrue);
      await container.pump();
      expect(container.read(query.exists), isFalse);
      storage.access = 'B';
      session.markAuthenticated(role: AppUserRole.vendor);
      stubDashboard();
      container.listen(query, (_, _) {});
      expect(container.read(query).hasValue, isFalse);
      expect((await container.read(query.future)).currency, 'Bearer B');
    },
  );

  test('successful writes refresh affected totals and leave unrelated reports alone', () async {
    final container = ProviderContainer.test(
      overrides: [
        secureStorageProvider.overrideWithValue(
          _InMemorySecureStorage(access: 'A'),
        ),
      ],
    );
    container
        .read(sessionProvider.notifier)
        .markAuthenticated(role: AppUserRole.vendor);
    final reads = <String, int>{};
    container.read(apiClientProvider).rawDio.httpClientAdapter = _StubAdapter((
      options,
    ) async {
      if (options.path.startsWith('/payments/operations/')) {
        return _jsonBody({
          'success': true,
          'data': {
            'result': {
              'payment': {'paymentId': 4},
            },
          },
        }, 200);
      }
      reads.update(options.path, (n) => n + 1, ifAbsent: () => 1);
      return _jsonBody({'success': true, 'data': <String, dynamic>{}}, 200);
    });
    final dashboard = vendorDashboardProvider(const DashboardRangeQuery());
    final report = paymentReportProvider(
      const ReportRangeQuery(fromDate: '2026-01-01', toDate: '2026-01-31'),
    );
    container.listen(dashboard, (_, _) {});
    container.listen(report, (_, _) {});
    await container.read(dashboard.future);
    await container.read(report.future);
    expect(
      await container
          .read(paymentControllerProvider.notifier)
          .deletePayment(paymentId: 5, customerId: 4),
      isTrue,
    );
    await container.pump();
    await container.read(dashboard.future);
    await container.read(report.future);
    expect(reads[ApiEndpoints.vendorDashboard], 2);
    expect(reads[ApiEndpoints.reportsPayments], 2);
    expect(
      await container
          .read(paymentControllerProvider.notifier)
          .recordPayment(customerId: 4, amount: 500),
      isNotNull,
    );
    await container.pump();
    await container.read(dashboard.future);
    await container.read(report.future);
    expect(reads[ApiEndpoints.vendorDashboard], 3);
    expect(reads[ApiEndpoints.reportsPayments], 3);

    expect(
      await container.read(expenseControllerProvider.notifier).deleteExpense(6),
      isTrue,
    );
    await container.pump();
    await container.read(dashboard.future);
    expect(reads[ApiEndpoints.vendorDashboard], 4);
    expect(reads[ApiEndpoints.reportsPayments], 3);

    expect(
      await container
          .read(cardControllerProvider.notifier)
          .deleteCardEntry(cardId: 7, customerId: 4),
      isTrue,
    );
    await container.pump();
    await container.read(dashboard.future);
    await container.read(report.future);
    expect(reads[ApiEndpoints.vendorDashboard], 5);
    expect(reads[ApiEndpoints.reportsPayments], 4);
  });

  test(
    'a delayed refresh cannot replace the next vendor credentials',
    () async {
      final storage = _InMemorySecureStorage(access: 'A', refresh: 'refreshA');
      final started = Completer<void>();
      final finish = Completer<void>();
      var active = true;
      final retry = Dio()
        ..httpClientAdapter = _StubAdapter((_) async {
          started.complete();
          await finish.future;
          return _jsonBody({
            'data': {'accessToken': 'old', 'refreshToken': 'old'},
          }, 200);
        });
      final dio = Dio()
        ..httpClientAdapter = _StubAdapter((_) async => _jsonBody({}, 401));
      dio.interceptors.add(
        AuthInterceptor(
          storage: storage,
          retryDio: retry,
          isCurrent: () => active,
          onSessionExpired: () => fail('expired new session'),
        ),
      );
      final request = expectLater(
        dio.get('/customers'),
        throwsA(isA<DioException>()),
      );
      await started.future;
      active = false;
      await storage.saveTokens(accessToken: 'B', refreshToken: 'refreshB');
      finish.complete();
      await request;
      expect(storage.access, 'B');
      expect(storage.refresh, 'refreshB');
      expect(storage.cleared, isFalse);
    },
  );

  group('ApiResponse & ApiException', () {
    test('parses standardized success envelope and pagination meta', () {
      final parsed = ApiResponse<List<String>>.fromJson({
        'success': true,
        'data': ['a', 'b'],
        'meta': {'total': 2, 'page': 1, 'limit': 20, 'totalPages': 1},
      }, (raw) => (raw as List<dynamic>).cast<String>());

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
    test(
      'refreshes expired token on 401 and retries original request',
      () async {
        final storage = _InMemorySecureStorage(
          access: 'expired-access',
          refresh: 'valid-refresh',
        );
        var expiredCalled = false;
        var refreshCalls = 0;

        final retryDio = Dio(
          BaseOptions(baseUrl: 'https://example.test/api/v1'),
        );
        retryDio.httpClientAdapter = _StubAdapter((options) async {
          if (options.path == ApiEndpoints.refresh) {
            refreshCalls++;
            return _jsonBody({
              'success': true,
              'data': {
                'accessToken': 'fresh-access',
                'refreshToken': 'fresh-refresh',
              },
            }, 200);
          }
          expect(options.headers['Authorization'], 'Bearer fresh-access');
          return _jsonBody({
            'success': true,
            'data': {'ok': true},
          }, 200);
        });

        final mainDio = Dio(
          BaseOptions(baseUrl: 'https://example.test/api/v1'),
        );
        mainDio.httpClientAdapter = _StubAdapter((options) async {
          expect(options.headers['Authorization'], 'Bearer expired-access');
          return _jsonBody({
            'success': false,
            'error': {'message': 'Expired'},
          }, 401);
        });
        mainDio.interceptors.add(
          AuthInterceptor(
            storage: storage,
            retryDio: retryDio,
            onSessionExpired: () async {
              expiredCalled = true;
            },
          ),
        );

        final response = await mainDio.get<Map<String, dynamic>>('/customers');
        expect(response.statusCode, 200);
        expect(response.data?['data'], {'ok': true});
        expect(refreshCalls, 1);
        expect(expiredCalled, isFalse);
        expect(await storage.getAccessToken(), 'fresh-access');
        expect(await storage.getRefreshToken(), 'fresh-refresh');
      },
    );

    test(
      'clears tokens and triggers session expiry when refresh fails',
      () async {
        final storage = _InMemorySecureStorage(
          access: 'expired-access',
          refresh: 'bad-refresh',
        );
        var expiredCalled = false;

        final retryDio = Dio(
          BaseOptions(baseUrl: 'https://example.test/api/v1'),
        );
        retryDio.httpClientAdapter = _StubAdapter(
          (_) async => _jsonBody({
            'success': false,
            'error': {'message': 'Invalid'},
          }, 401),
        );

        final mainDio = Dio(
          BaseOptions(baseUrl: 'https://example.test/api/v1'),
        );
        mainDio.httpClientAdapter = _StubAdapter(
          (_) async => _jsonBody({
            'success': false,
            'error': {'message': 'Expired'},
          }, 401),
        );
        mainDio.interceptors.add(
          AuthInterceptor(
            storage: storage,
            retryDio: retryDio,
            onSessionExpired: () async {
              expiredCalled = true;
              await storage.clearTokens();
            },
          ),
        );

        await expectLater(
          () => mainDio.get<Map<String, dynamic>>('/customers'),
          throwsA(isA<DioException>()),
        );
        expect(storage.cleared, isTrue);
        expect(expiredCalled, isTrue);
      },
    );
  });
}
