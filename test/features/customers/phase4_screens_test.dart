import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/services/file_download_service.dart';
import 'package:monthly_cards/core/services/launcher_service.dart';
import 'package:monthly_cards/core/storage/local_prefs_service.dart';
import 'package:monthly_cards/features/customers/data/models/customer_models.dart';
import 'package:monthly_cards/features/customers/presentation/add_edit_customer_screen.dart';
import 'package:monthly_cards/features/customers/presentation/customer_detail_screen.dart';
import 'package:monthly_cards/features/customers/presentation/customers_screen.dart';
import 'package:monthly_cards/features/customers/providers/customer_providers.dart';
import 'package:monthly_cards/features/drivers/data/models/driver_models.dart';
import 'package:monthly_cards/features/drivers/presentation/drivers_screen.dart';
import 'package:monthly_cards/features/drivers/providers/driver_providers.dart';
import 'package:monthly_cards/features/products/data/models/product_models.dart';
import 'package:monthly_cards/features/products/providers/product_providers.dart';
import 'package:monthly_cards/features/routes/data/models/route_models.dart';
import 'package:monthly_cards/features/routes/presentation/routes_screen.dart';
import 'package:monthly_cards/features/routes/providers/route_providers.dart';
import 'package:monthly_cards/features/settings/data/models/vendor_profile_models.dart';
import 'package:monthly_cards/features/settings/providers/settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> setupPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  testWidgets('CustomersScreen renders pastel monogram customer cards', (
    tester,
  ) async {
    final prefs = await setupPrefs();
    const filter = CustomerFilter(
      search: '',
      eventCustomer: 'no',
      status: 'active',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          customersListProvider(filter).overrideWith(
            (ref) async => const [
              CustomerItem(
                customerId: 1,
                vendorId: 7,
                name: 'Ali Mohammed',
                contact: '9876543210',
              ),
              CustomerItem(
                customerId: 2,
                vendorId: 7,
                name: 'Ramesh Kumar',
                contact: '8765432109',
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: CustomersScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AM'), findsOneWidget);
    expect(find.text('Ali Mohammed'), findsOneWidget);
    expect(find.text('+91 98765 43210'), findsOneWidget);
    expect(find.text('RK'), findsOneWidget);
  });

  testWidgets('AddEditCustomerScreen validates required fields', (tester) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          vendorProfileProvider.overrideWith(
            (ref) async => const VendorProfile(
              vendorId: 7,
              name: 'Aqua',
              email: 'a@b.com',
              contact: '9876543210',
            ),
          ),
          productsListProvider.overrideWith(
            (ref) async => const ProductsListResult(
              active: [],
              suspended: [],
              totalActiveProducts: 0,
              totalStock: 0,
            ),
          ),
          routesListProvider.overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: AddEditCustomerScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Event Organizer'), findsOneWidget);

    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(find.text('Mobile number is required'), findsOneWidget);
    expect(find.text('Name is required'), findsOneWidget);
  });

  testWidgets('DriversScreen displays driver cards and uncollected amount', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          driversListProvider.overrideWith(
            (ref) async => const [
              DriverItem(
                id: 1,
                vendorId: 7,
                name: 'Vikram Yadav',
                contact: '9811122233',
                uncollectedAmount: 450,
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: DriversScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vikram Yadav'), findsOneWidget);
    expect(find.text('Uncollected: ₹450'), findsOneWidget);
  });

  testWidgets('RoutesScreen displays route cards and customer counts', (
    tester,
  ) async {
    final prefs = await setupPrefs();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          routesListProvider.overrideWith(
            (ref) async => const [
              RouteItem(routeId: 1, name: 'North Sector', customerCount: 18),
            ],
          ),
        ],
        child: const MaterialApp(home: RoutesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('North Sector'), findsOneWidget);
    expect(find.text('18 customer(s)'), findsOneWidget);
  });

  testWidgets(
    'AddEditCustomerScreen shares credentials via WhatsApp and shows PIN dialog',
    (tester) async {
      final prefs = await setupPrefs();
      final fakeLauncher = _FakeLauncherService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            launcherServiceProvider.overrideWithValue(fakeLauncher),
            customerControllerProvider.overrideWith(_FakeCustomerController.new),
            vendorProfileProvider.overrideWith(
              (ref) async => const VendorProfile(
                vendorId: 7,
                name: 'Aqua Pure',
                email: 'a@b.com',
                contact: '9876543210',
              ),
            ),
            productsListProvider.overrideWith(
              (ref) async => const ProductsListResult(
                active: [],
                suspended: [],
                totalActiveProducts: 0,
                totalStock: 0,
              ),
            ),
            routesListProvider.overrideWith((ref) async => const []),
          ],
          child: const MaterialApp(home: AddEditCustomerScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Share login ID & temporary PIN on WhatsApp'),
        findsOneWidget,
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '9876543210');
      await tester.enterText(fields.at(1), 'Suresh Verma');
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(fakeLauncher.lastPhoneDigits, '919876543210');
      expect(fakeLauncher.lastMessage, contains('ID: 9876543210'));
      expect(fakeLauncher.lastMessage, contains('Password: 4821'));
      expect(fakeLauncher.lastMessage, contains('Aqua Pure'));

      expect(find.text('Customer Login Credentials'), findsOneWidget);
      expect(find.text('4821'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Customer Login Credentials'), findsNothing);
    },
  );

  testWidgets(
    'CustomerDetailScreen renders QR PNG bytes and shares QR image on Share tap',
    (tester) async {
      final prefs = await setupPrefs();
      final fakeDownload = _FakeFileDownloadService();

      final pngBytes = await tester.runAsync(
        () => const FileDownloadService().buildQrCardPngBytes(
          qrData: 'Ali/99',
          title: 'Ali Mohammed',
          subtitle: 'ID: 99',
        ),
      );
      expect(pngBytes, isNotNull);
      expect(pngBytes!.take(4).toList(), [137, 80, 78, 71]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            fileDownloadServiceProvider.overrideWithValue(fakeDownload),
            customerDetailProvider(99).overrideWith(
              (ref) async => const CustomerItem(
                customerId: 99,
                vendorId: 7,
                name: 'Ali Mohammed',
                contact: '9876543210',
              ),
            ),
            customerProductsProvider(99).overrideWith((ref) async => const []),
            customerQrProvider(99).overrideWith(
              (ref) async => const CustomerQrData(
                customerId: 99,
                customerName: 'Ali Mohammed',
                qrPayload: 'Ali Mohammed/99',
              ),
            ),
          ],
          child: const MaterialApp(home: CustomerDetailScreen(customerId: 99)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.qr_code_2_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Customer QR Code'), findsOneWidget);
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();

      expect(fakeDownload.lastQrData, 'Ali Mohammed/99');
      expect(fakeDownload.lastTitle, 'Ali Mohammed');
      expect(fakeDownload.lastFilename, 'customer_qr_99.png');
    },
  );
}

class _FakeFileDownloadService extends FileDownloadService {
  String? lastQrData;
  String? lastTitle;
  String? lastFilename;

  @override
  Future<String> shareQrCardImage({
    required String qrData,
    required String title,
    String? subtitle,
    required String filename,
    required String shareText,
  }) async {
    lastQrData = qrData;
    lastTitle = title;
    lastFilename = filename;
    return '/tmp/$filename';
  }
}

class _FakeLauncherService extends LauncherService {
  String? lastPhoneDigits;
  String? lastMessage;

  @override
  Future<bool> openWhatsApp({
    required String phoneDigits,
    String? message,
  }) async {
    lastPhoneDigits = phoneDigits;
    lastMessage = message;
    return true;
  }
}

class _FakeCustomerController extends CustomerController {
  @override
  Future<CustomerItem?> createCustomer({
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
    return CustomerItem(
      customerId: 99,
      vendorId: 7,
      name: name,
      contact: contact,
      temporaryPassword: '4821',
    );
  }
}
