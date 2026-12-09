/// Named route identifiers and paths for `GoRouter`.
class RouteNames {
  const RouteNames._();

  // Public / Auth routes
  static const String login = 'login';
  static const String loginPath = '/login';

  static const String register = 'register';
  static const String registerPath = '/register';

  static const String forgotPassword = 'forgot-password';
  static const String forgotPasswordPath = '/forgot-password';

  // Primary 4-Tab Shell
  static const String customers = 'customers';
  static const String customersPath = '/customers';

  static const String dailyEntries = 'daily-entries';
  static const String dailyEntriesPath = '/daily-entries';

  static const String reports = 'reports';
  static const String reportsPath = '/reports';

  static const String settings = 'settings';
  static const String settingsPath = '/settings';

  // Authenticated Operational Routes
  static const String changePassword = 'change-password';
  static const String changePasswordPath = '/change-password';

  static const String editProfile = 'edit-profile';
  static const String editProfilePath = '/edit-profile';

  static const String subscriptionPlans = 'subscription-plans';
  static const String subscriptionPlansPath = '/plans';

  static const String products = 'products';
  static const String productsPath = '/products';

  static const String productStock = 'product-stock';
  static const String productStockPath = '/products/stock';

  static const String tutorials = 'tutorials';
  static const String tutorialsPath = '/tutorials';

  static const String helpSupport = 'help-support';
  static const String helpSupportPath = '/help-support';

  static const String addCustomer = 'add-customer';
  static const String addCustomerPath = '/customers/add';

  static const String customerDetail = 'customer-detail';
  static const String customerDetailPath = '/customers/detail';

  static const String inactiveCustomers = 'inactive-customers';
  static const String inactiveCustomersPath = '/customers/inactive';

  static const String qrScanner = 'qr-scanner';
  static const String qrScannerPath = '/qr-scanner';

  static const String drivers = 'drivers';
  static const String driversPath = '/drivers';

  static const String driverPayouts = 'driver-payouts';
  static const String driverPayoutsPath = '/drivers/payouts';

  static const String driverCollections = 'driver-collections';
  static const String driverCollectionsPath = '/drivers/collections';

  static const String routes = 'routes';
  static const String routesPath = '/routes';

  static const String routeSheet = 'route-sheet';
  static const String routeSheetPath = '/routes/sheet';

  static const String customerCards = 'customer-cards';
  static const String customerCardsPath = '/customers/cards';

  static const String orders = 'orders';
  static const String ordersPath = '/orders';

  static const String payments = 'payments';
  static const String paymentsPath = '/payments';

  static const String customerPaymentHistory = 'customer-payment-history';
  static const String customerPaymentHistoryPath = '/payments/customer';

  static const String deposits = 'deposits';
  static const String depositsPath = '/deposits';

  static const String dispensers = 'dispensers';
  static const String dispensersPath = '/dispensers';

  static const String expenses = 'expenses';
  static const String expensesPath = '/expenses';

  static const String dashboard = 'dashboard';
  static const String dashboardPath = '/dashboard';

  static const String invoices = 'invoices';
  static const String invoicesPath = '/invoices';

  static const String statements = 'statements';
  static const String statementsPath = '/statements';

  static const String notifications = 'notifications';
  static const String notificationsPath = '/notifications';

  static const String designShowcase = 'design-showcase';
  static const String designShowcasePath = '/design-showcase';
}
