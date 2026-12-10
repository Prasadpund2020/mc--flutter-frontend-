/// Central registry of `/api/v1` endpoints exposed by `monthlycards_node_backend`.
class ApiEndpoints {
  const ApiEndpoints._();

  // Health & Public Config
  static const String health = '/health';
  static const String healthReady = '/health/ready';
  static const String publicHelp = '/public/help';
  static const String publicAppConfig = '/public/app-config';

  // Auth
  static const String vendorLogin = '/auth/vendor/login';
  static const String vendorRegister = '/auth/vendor/register';
  static const String driverLogin = '/auth/driver/login';
  static const String customerLogin = '/auth/customer/login';
  static const String customerPinStatus = '/auth/customer/pin-status';
  static const String customerPinSetup = '/auth/customer/pin-setup';
  static const String checkAvailability = '/auth/check-availability';
  static const String otpRequest = '/auth/otp/request';
  static const String otpVerify = '/auth/otp/verify';
  static const String passwordReset = '/auth/password/reset';
  static const String passwordChange = '/auth/password/change';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';

  // Reference & Plans
  static const String countries = '/reference/countries';
  static String states(int countryId) => '/reference/countries/$countryId/states';
  static String cities(int stateId) => '/reference/states/$stateId/cities';
  static const String languages = '/reference/languages';
  static const String tutorials = '/reference/tutorials';
  static const String appVersion = '/reference/app-version';
  static const String webinar = '/reference/webinar';
  static const String plans = '/plans';

  // Vendor & Settings
  static const String vendorUsage = '/vendor/usage';
  static const String vendorProfile = '/vendor/profile';
  static const String vendorLocation = '/vendor/location';
  static const String vendorStockSetting = '/vendor/settings/stock';
  static const String vendorLogo = '/vendor/logo';

  // Products & Stock
  static const String products = '/products';
  static const String productUnits = '/products/units';
  static String productById(int id) => '/products/$id';
  static String productStatus(int id) => '/products/$id/status';
  static String productAssignAll(int id) => '/products/$id/assign-all-customers';
  static String productStock(int id) => '/products/$id/stock';
  static String productStockEntry(int id, int stockId) => '/products/$id/stock/$stockId';

  // Customers & QR
  static const String customers = '/customers';
  static const String inactiveCustomers = '/customers/inactive';
  static const String exportCustomers = '/customers/export';
  static String customerById(int id) => '/customers/$id';
  static String customerPosition(int id) => '/customers/$id/position';
  static String customerStatus(int id) => '/customers/$id/status';
  static String customerQr(int id) => '/customers/$id/qr';
  static String customerProducts(int id) => '/customers/$id/products';
  static String customerProductAssignment(int customerId, int assignmentId) =>
      '/customers/$customerId/products/$assignmentId';
  static const String vendorQrPosterPdf = '/qr/vendor/poster.pdf';

  // Drivers & Routes
  static const String drivers = '/drivers';
  static String driverById(int id) => '/drivers/$id';
  static String driverStatus(int id) => '/drivers/$id/status';
  static const String allDriverCollections = '/drivers/collections';
  static String driverCollections(int id) => '/drivers/$id/collections';
  static const String markDriverCollections = '/drivers/collections/mark-collected';
  static const String driverPayoutsSummary = '/drivers/payouts/summary';
  static String driverPayouts(int id) => '/drivers/$id/payouts';
  static String driverPayoutEntry(int id, int payoutId) => '/drivers/$id/payouts/$payoutId';
  static const String routes = '/routes';
  static String routeById(int id) => '/routes/$id';
  static String routeCustomers(int id) => '/routes/$id/customers';
  static String routeCustomerEntry(int id, int customerId) => '/routes/$id/customers/$customerId';

  // Cards (Daily Entries) & Orders
  static const String cards = '/cards';
  static const String cardsAdjustBalance = '/cards/adjust-balance';
  static String cardById(int cardId) => '/cards/$cardId';
  static const String cardsPreview = '/cards/preview';
  static String customerMonthlyCard(int customerId) => '/cards/customer/$customerId/monthly';
  static String customerCardSummary(int customerId) => '/cards/customer/$customerId/summary';
  static const String orders = '/orders';
  static String orderById(int orderId) => '/orders/$orderId';
  static String completeOrder(int orderId) => '/orders/$orderId/complete';
  static String remindOrder(int orderId) => '/orders/$orderId/remind';

  // Payments, Assets & Expenses
  static const String payments = '/payments';
  static String paymentById(int id) => '/payments/$id';
  static const String paymentsSummary = '/payments/summary';
  static const String paymentsExport = '/payments/export';
  static String customerPayments(int customerId) => '/payments/customer/$customerId';
  static String remindCustomerPayment(int customerId) => '/payments/customer/$customerId/remind';
  static const String paymentsUpiId = '/payments/upi-id';
  static const String paymentLinks = '/payments/links';
  static String paymentLinkByCode(String code) => '/payments/links/$code';
  static const String deposits = '/deposits';
  static const String depositsPdf = '/deposits/pdf';
  static String depositById(int id) => '/deposits/$id';
  static String returnDeposit(int id) => '/deposits/$id/return';
  static const String dispensers = '/dispensers';
  static String dispenserById(int id) => '/dispensers/$id';
  static String collectDispenser(int id) => '/dispensers/$id/collect';
  static const String expenses = '/expenses';
  static String expenseById(int id) => '/expenses/$id';
  static const String expenseSuggestions = '/expenses/suggestions';

  // Dashboards, Reports, Invoices & Statements
  static const String vendorDashboard = '/dashboard/vendor';
  static const String customerDashboard = '/dashboard/customer';
  static const String reportsCards = '/reports/cards';
  static const String reportsPayments = '/reports/payments';
  static const String reportsDrivers = '/reports/drivers';
  static const String invoices = '/invoices';
  static const String nextInvoiceNumber = '/invoices/next-number';
  static const String invoicePreview = '/invoices/preview';
  static String invoicePdf(int id) => '/invoices/$id/pdf';
  static String customerStatement(int customerId) => '/statements/customer/$customerId';
  static const String batchStatements = '/statements/batch';

  // Notifications & Telemetry
  static const String notifications = '/notifications';
  static String notificationById(int id) => '/notifications/$id';
  static const String notificationsCleanup = '/notifications/cleanup';
  static const String notificationDeviceToken = '/notifications/device-token';
  static const String notificationMessagingStatus = '/notifications/messaging-status';
  static const String notificationTestEmail = '/notifications/test-email';
  static const String telemetryAppDownload = '/telemetry/app-download';
  static const String telemetryLinkAppDownload = '/telemetry/app-download/link-account';
  static const String telemetryLinkClick = '/telemetry/link-click';
}
