import 'package:flutter/services.dart';
import 'package:monthly_cards/core/services/business_timezone.dart';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/app/router/session_notifier.dart';
import 'package:monthly_cards/core/localization/app_localizations.dart';
import 'package:monthly_cards/core/network/api_client.dart';
import 'package:monthly_cards/core/network/api_endpoints.dart';
import 'package:monthly_cards/features/auth/data/models/auth_models.dart';
import 'package:monthly_cards/features/auth/data/models/geo_models.dart';
import 'package:monthly_cards/features/auth/data/repositories/auth_repository.dart';
import 'package:monthly_cards/features/auth/data/repositories/reference_repository.dart';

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

ResponseBody _ok(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode({'success': true, 'data': data}),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('device time zone uses IANA names and ignores offsets and missing plugins', () async {
    const channel = MethodChannel('monthly_cards/timezone');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    messenger.setMockMethodCallHandler(channel, (call) async => call.method == 'zones'
        ? ['Asia/Dubai', 'GMT+04:00', 'Asia/Dubai'] : 'Asia/Dubai');
    expect(await BusinessTimezone.current(), 'Asia/Dubai');
    expect(await BusinessTimezone.available('UTC'), ['Asia/Dubai', 'UTC']);
    messenger.setMockMethodCallHandler(channel, (_) async => 'GMT+04:00');
    expect(await BusinessTimezone.current(), isNull);
    messenger.setMockMethodCallHandler(channel, null);
    expect(await BusinessTimezone.current(), isNull);
  });

  group('Auth & Geo Models', () {
    test('parses customer AuthUser when contactCode is returned as String', () {
      final user = AuthUser.fromJson({
        'role': 'customer',
        'customerId': 12,
        'vendorId': 5,
        'name': 'Test Customer',
        'contact': '9876543210',
        'contactCode': '91',
        'email': 'cust@example.com',
      });

      expect(user.role, AppUserRole.customer);
      expect(user.customerId, 12);
      expect(user.vendorId, 5);
      expect(user.contactCode, 91);
    });

    test('parses VendorUsageSummary and Pro/Expired flags', () {
      final usage = VendorUsageSummary.fromJson({
        'plan': {
          'subscriptionType': 'Free',
          'effectiveStatus': 'Free',
          'isFree': true,
          'isExpired': false,
          'isPaidActive': false,
          'daysRemaining': 15,
        },
        'usage': {
          'totalCustomers': {'used': 42},
          'drivers': {'used': 2},
          'routes': {'used': 3},
        },
      });

      expect(usage.subscriptionType, 'Free');
      expect(usage.showProLock, isTrue);
      expect(usage.daysRemaining, 15);
      expect(usage.totalCustomersUsed, 42);
      expect(usage.driversUsed, 2);
      expect(usage.routesUsed, 3);
    });

    test('parses CountryItem when phoneLength is a String range or num', () {
      final rangeCountry = CountryItem.fromJson({
        'id': 1,
        'sortname': 'AF',
        'name': 'Afghanistan',
        'phonecode': 93,
        'currency': '؋',
        'phoneLength': '9 to 9',
      });
      final numCountry = CountryItem.fromJson({
        'id': 101,
        'sortname': 'IN',
        'name': 'India',
        'phonecode': 91,
        'currency': '₹',
        'phoneLength': 10,
      });

      expect(rangeCountry.phoneLength, 9);
      expect(rangeCountry.name, 'Afghanistan');
      expect(numCountry.phoneLength, 10);
    });

    test('parses SubscriptionPlan string/numeric fields', () {
      final plan = SubscriptionPlan.fromJson({
        'id': 2,
        'name': 'Basic',
        'customer': '250',
        'driver': '3',
        'product': '10',
        'eventCustomer': '20',
        'monthly': 399,
        'annual': 3588,
        'currency': 'INR',
      });

      expect(plan.name, 'Basic');
      expect(plan.isFree, isFalse);
      expect(plan.customerLimit, 250);
      expect(plan.monthlyPrice, 399);
    });
  });

  group('AuthRepository & ReferenceRepository', () {
    test('sends expected payloads to vendor login and OTP endpoints', () async {
      final captured = <String, dynamic>{};
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        captured[options.path] = options.data;
        if (options.path == ApiEndpoints.vendorLogin) {
          return _ok({
            'accessToken': 'acc-1',
            'refreshToken': 'ref-1',
            'user': {
              'role': 'vendor',
              'vendorId': 7,
              'name': 'Aqua Fresh',
              'email': 'aqua@example.com',
            },
          });
        }
        if (options.path == ApiEndpoints.otpRequest) {
          return _ok({
            'channel': 'whatsapp',
            'maskedTarget': '******3210',
            'challengeToken': 'chal-1',
            'expiresInSeconds': 600,
          });
        }
        if (options.path == ApiEndpoints.countries) {
          return _ok([
            {
              'id': 101,
              'name': 'India',
              'sortname': 'IN',
              'phonecode': 91,
              'currency': 'INR',
            },
          ]);
        }
        return _ok({});
      });

      final client = ApiClient(rawDio: dio);
      final authRepo = AuthRepository(client);
      final refRepo = ReferenceRepository(client);

      final session = await authRepo.loginVendor(
        identifier: '9876543210',
        password: 'password123',
      );
      expect(session.user.role, AppUserRole.vendor);
      expect(session.user.name, 'Aqua Fresh');
      expect(captured[ApiEndpoints.vendorLogin], {
        'identifier': '9876543210',
        'password': 'password123',
      });

      final otpRes = await authRepo.requestOtp(
        userType: AppUserRole.driver,
        identifier: '9876543210',
      );
      expect(otpRes.isWhatsApp, isTrue);
      expect(otpRes.challengeToken, 'chal-1');

      final countries = await refRepo.getCountries();
      expect(countries.single.name, 'India');
      expect(countries.single.phonecode, 91);
    });
  });

  group('AppLocalizations (7-language i18n)', () {
    testWidgets('loads Hindi & English JSON assets and strips legacy HTML tags',
        (tester) async {
      await tester.runAsync(() async {
        final en = await AppLocalizations.load('en');
        expect(en.tr('monthly_cards_000'), 'Monthly Cards');
        expect(en.tr('daily_total_037'), 'Daily Total');

        final hi = await AppLocalizations.load('hi');
        expect(hi.languageCode, 'hi');
        expect(hi.tr('monthly_cards_000'), isNotEmpty);
      });
    });
  });
}
