import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/app_update_service.dart';
import '../../core/services/launcher_service.dart';
import 'app_drawer_provider.dart';
import '../../features/auth/presentation/change_password_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/assets_tracking/presentation/assets_tracking_screen.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/notifications/providers/notification_providers.dart';
import '../../features/billing/presentation/invoices_screen.dart';
import '../../features/billing/presentation/statements_screen.dart';
import '../../features/cards/presentation/customer_monthly_card_screen.dart';
import '../../features/cards/presentation/daily_entries_screen.dart';
import '../../features/customers/data/models/customer_models.dart';
import '../../features/customers/presentation/add_edit_customer_screen.dart';
import '../../features/customers/presentation/customer_detail_screen.dart';
import '../../features/customers/presentation/customers_screen.dart';
import '../../features/customers/presentation/inactive_customers_screen.dart';
import '../../features/customers/presentation/qr_scanner_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/drivers/presentation/driver_collections_screen.dart';
import '../../features/drivers/presentation/driver_payouts_screen.dart';
import '../../features/drivers/presentation/drivers_screen.dart';
import '../../features/expenses/presentation/expenses_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/orders/presentation/orders_screen.dart';
import '../../features/payments/presentation/customer_payment_history_screen.dart';
import '../../features/payments/presentation/payments_screen.dart';
import '../../features/products/presentation/products_screen.dart';
import '../../features/products/presentation/stock_history_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/routes/presentation/route_delivery_sheet_screen.dart';
import '../../features/routes/presentation/routes_screen.dart';
import '../../features/settings/presentation/design_showcase_screen.dart';
import '../../features/settings/presentation/edit_profile_screen.dart';
import '../../features/settings/presentation/help_support_screen.dart';
import '../../features/settings/presentation/subscription_plans_screen.dart';
import '../../features/settings/presentation/tutorials_screen.dart';
import '../../shared/widgets/mc_widgets.dart';
import '../config/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'route_names.dart';
import 'session_notifier.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<SessionState>(sessionProvider, (_, _) => refreshNotifier.refresh());
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: RouteNames.loginPath,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final location = state.matchedLocation;
      final isPublicRoute = location == RouteNames.loginPath ||
          location == RouteNames.registerPath ||
          location == RouteNames.forgotPasswordPath ||
          location == RouteNames.designShowcasePath;

      if (!session.isAuthenticated && !isPublicRoute) {
        return RouteNames.loginPath;
      }
      if (session.isAuthenticated &&
          (location == RouteNames.loginPath ||
              location == RouteNames.registerPath)) {
        return session.role == AppUserRole.customer
            ? RouteNames.dailyEntriesPath
            : RouteNames.customersPath;
      }
      if (session.isAuthenticated &&
          session.role == AppUserRole.customer &&
          location == RouteNames.customersPath) {
        return RouteNames.dailyEntriesPath;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: RouteNames.loginPath,
        name: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteNames.registerPath,
        name: RouteNames.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: RouteNames.forgotPasswordPath,
        name: RouteNames.forgotPassword,
        builder: (context, state) {
          final roleParam = state.uri.queryParameters['role'];
          final initialRole = switch (roleParam) {
            'driver' => AppUserRole.driver,
            'customer' => AppUserRole.customer,
            _ => AppUserRole.vendor,
          };
          return ForgotPasswordScreen(initialRole: initialRole);
        },
      ),
      GoRoute(
        path: RouteNames.changePasswordPath,
        name: RouteNames.changePassword,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.editProfilePath,
        name: RouteNames.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.subscriptionPlansPath,
        name: RouteNames.subscriptionPlans,
        builder: (context, state) => const SubscriptionPlansScreen(),
      ),
      GoRoute(
        path: RouteNames.productsPath,
        name: RouteNames.products,
        builder: (context, state) => const ProductsScreen(),
      ),
      GoRoute(
        path: RouteNames.productStockPath,
        name: RouteNames.productStock,
        builder: (context, state) {
          final id = int.tryParse(state.uri.queryParameters['id'] ?? '') ?? 0;
          final name = state.uri.queryParameters['name'] ?? 'Product';
          return StockHistoryScreen(productId: id, productName: name);
        },
      ),
      GoRoute(
        path: RouteNames.tutorialsPath,
        name: RouteNames.tutorials,
        builder: (context, state) => const TutorialsScreen(),
      ),
      GoRoute(
        path: RouteNames.helpSupportPath,
        name: RouteNames.helpSupport,
        builder: (context, state) => const HelpSupportScreen(),
      ),
      GoRoute(
        path: RouteNames.addCustomerPath,
        name: RouteNames.addCustomer,
        builder: (context, state) => AddEditCustomerScreen(
          existing: state.extra is CustomerItem ? state.extra as CustomerItem : null,
        ),
      ),
      GoRoute(
        path: RouteNames.customerDetailPath,
        name: RouteNames.customerDetail,
        builder: (context, state) {
          final id = int.tryParse(state.uri.queryParameters['id'] ?? '') ?? 0;
          return CustomerDetailScreen(customerId: id);
        },
      ),
      GoRoute(
        path: RouteNames.inactiveCustomersPath,
        name: RouteNames.inactiveCustomers,
        builder: (context, state) => const InactiveCustomersScreen(),
      ),
      GoRoute(
        path: RouteNames.qrScannerPath,
        name: RouteNames.qrScanner,
        builder: (context, state) => const QrScannerScreen(),
      ),
      GoRoute(
        path: RouteNames.driversPath,
        name: RouteNames.drivers,
        builder: (context, state) => const DriversScreen(),
      ),
      GoRoute(
        path: RouteNames.driverPayoutsPath,
        name: RouteNames.driverPayouts,
        builder: (context, state) {
          final id = int.tryParse(state.uri.queryParameters['id'] ?? '') ?? 0;
          final name = state.uri.queryParameters['name'] ?? 'Driver';
          return DriverPayoutsScreen(driverId: id, driverName: name);
        },
      ),
      GoRoute(
        path: RouteNames.routesPath,
        name: RouteNames.routes,
        builder: (context, state) => const RoutesScreen(),
      ),
      GoRoute(
        path: RouteNames.routeSheetPath,
        name: RouteNames.routeSheet,
        builder: (context, state) {
          final id = int.tryParse(state.uri.queryParameters['id'] ?? '') ?? 0;
          final name = state.uri.queryParameters['name'] ?? 'Route';
          return RouteDeliverySheetScreen(routeId: id, routeName: name);
        },
      ),
      GoRoute(
        path: RouteNames.customerCardsPath,
        name: RouteNames.customerCards,
        builder: (context, state) {
          final id = int.tryParse(state.uri.queryParameters['id'] ?? '') ?? 0;
          final productId =
              int.tryParse(state.uri.queryParameters['productId'] ?? '');
          return CustomerMonthlyCardScreen(
            customerId: id,
            initialProductId: productId,
          );
        },
      ),
      GoRoute(
        path: RouteNames.ordersPath,
        name: RouteNames.orders,
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'] ?? 'upcoming';
          return OrdersScreen(initialMode: mode);
        },
      ),
      GoRoute(
        path: RouteNames.paymentsPath,
        name: RouteNames.payments,
        builder: (context, state) {
          final status = state.uri.queryParameters['status'] ?? 'all';
          return PaymentsScreen(initialStatus: status);
        },
      ),
      GoRoute(
        path: RouteNames.driverCollectionsPath,
        name: RouteNames.driverCollections,
        builder: (context, state) {
          final driverId =
              int.tryParse(state.uri.queryParameters['driverId'] ?? '');
          return DriverCollectionsScreen(initialDriverId: driverId);
        },
      ),
      GoRoute(
        path: RouteNames.customerPaymentHistoryPath,
        name: RouteNames.customerPaymentHistory,
        builder: (context, state) {
          final id = int.tryParse(state.uri.queryParameters['id'] ?? '') ?? 0;
          return CustomerPaymentHistoryScreen(customerId: id);
        },
      ),
      GoRoute(
        path: RouteNames.depositsPath,
        name: RouteNames.deposits,
        builder: (context, state) => const AssetsTrackingScreen(initialTab: 0),
      ),
      GoRoute(
        path: RouteNames.dispensersPath,
        name: RouteNames.dispensers,
        builder: (context, state) => const AssetsTrackingScreen(initialTab: 1),
      ),
      GoRoute(
        path: RouteNames.expensesPath,
        name: RouteNames.expenses,
        builder: (context, state) => const ExpensesScreen(),
      ),
      GoRoute(
        path: RouteNames.dashboardPath,
        name: RouteNames.dashboard,
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: RouteNames.invoicesPath,
        name: RouteNames.invoices,
        builder: (context, state) {
          final customerId =
              int.tryParse(state.uri.queryParameters['customerId'] ?? '');
          return InvoicesScreen(customerId: customerId);
        },
      ),
      GoRoute(
        path: RouteNames.statementsPath,
        name: RouteNames.statements,
        builder: (context, state) {
          final customerId =
              int.tryParse(state.uri.queryParameters['customerId'] ?? '');
          return StatementsScreen(initialCustomerId: customerId);
        },
      ),
      GoRoute(
        path: RouteNames.notificationsPath,
        name: RouteNames.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: RouteNames.designShowcasePath,
        name: RouteNames.designShowcase,
        builder: (context, state) => const DesignShowcaseScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MainAppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.customersPath,
                name: RouteNames.customers,
                builder: (context, state) => const CustomersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.dailyEntriesPath,
                name: RouteNames.dailyEntries,
                builder: (context, state) => const DailyEntriesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.reportsPath,
                name: RouteNames.reports,
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.settingsPath,
                name: RouteNames.settings,
                builder: (context, state) => const _SettingsHubScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _MainAppShell extends ConsumerStatefulWidget {
  const _MainAppShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<_MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends ConsumerState<_MainAppShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final role = ref.watch(sessionProvider).role;
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final navigationShell = widget.navigationShell;

    final tabTitles = [
      role == AppUserRole.customer
          ? l10n.tr('dashboard', defaultValue: 'Dashboard')
          : l10n.tr('customers_002', defaultValue: 'Customers'),
      l10n.tr('cards_001', defaultValue: 'Daily Entries'),
      l10n.tr('reports_010', defaultValue: 'Reports'),
      l10n.tr('setting', defaultValue: 'Settings'),
    ];

    return McScaffold(
      scaffoldKey: _scaffoldKey,
      title: tabTitles[navigationShell.currentIndex],
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded, color: AppColors.surface),
        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      actions: [
        IconButton(
          tooltip: l10n.tr('notification_208', defaultValue: 'Notifications'),
          icon: Badge.count(
            count: unreadCount,
            isLabelVisible: unreadCount > 0,
            child: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.surface,
            ),
          ),
          onPressed: () {
            ref.invalidate(notificationsListProvider(null));
            context.push(RouteNames.notificationsPath);
          },
        ),
        IconButton(
          tooltip: l10n.tr('change_language', defaultValue: 'Change Language'),
          icon: const Icon(Icons.translate_rounded, color: AppColors.surface),
          onPressed: () => LanguagePickerSheet.show(context),
        ),
        IconButton(
          tooltip: 'Component Showcase',
          icon: const Icon(Icons.palette_outlined, color: AppColors.surface),
          onPressed: () => context.push(RouteNames.designShowcasePath),
        ),
      ],
      drawer: ref.watch(appDrawerBuilderProvider)(
        context,
        _scaffoldKey,
        onSelectBranch: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
      body: navigationShell,
      bottomWidget: McBottomNav(
        currentIndex: navigationShell.currentIndex,
        firstTabLabel: role == AppUserRole.customer ? 'Dashboard' : 'Customers',
        onTap: (index) {
          if (index == 0 && role == AppUserRole.customer) {
            context.go(RouteNames.dashboardPath);
            return;
          }
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}

class _SettingsHubScreen extends ConsumerWidget {
  const _SettingsHubScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final l10n = ref.watch(l10nProvider);
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                const McBrandLogo(size: 56),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(session.displayName, style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${session.role.name.toUpperCase()} • ${session.user?.email ?? session.user?.contact ?? ''}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (session.role == AppUserRole.vendor) ...[
          _SettingsTile(
            icon: Icons.storefront_outlined,
            title: l10n.tr('edit_profile_021', defaultValue: 'Edit Profile'),
            onTap: () => context.push(RouteNames.editProfilePath),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingsTile(
            icon: Icons.water_drop_outlined,
            title: l10n.tr('my_products_003', defaultValue: 'My Products'),
            onTap: () => context.push(RouteNames.productsPath),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingsTile(
            icon: Icons.workspace_premium_outlined,
            title: 'Subscription & Plans',
            subtitle: session.usage?.subscriptionType,
            onTap: () => context.push(RouteNames.subscriptionPlansPath),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        _SettingsTile(
          icon: Icons.lock_reset_rounded,
          title: l10n.tr(
            'update_password_title',
            defaultValue: 'Update Password',
          ),
          onTap: () => context.push(RouteNames.changePasswordPath),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SettingsTile(
          icon: Icons.translate_rounded,
          title: l10n.tr('change_language', defaultValue: 'Change Language'),
          subtitle: l10n.languageCode.toUpperCase(),
          onTap: () => LanguagePickerSheet.show(context),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SettingsTile(
          icon: Icons.ondemand_video_outlined,
          title: l10n.tr('how_to_use_024', defaultValue: 'How to Use'),
          onTap: () => context.push(RouteNames.tutorialsPath),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SettingsTile(
          icon: Icons.support_agent_rounded,
          title: 'Help & Support',
          onTap: () => context.push(RouteNames.helpSupportPath),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SettingsTile(
          icon: Icons.system_update_rounded,
          title: 'Check for App Updates',
          onTap: () async {
            final appType = session.role == AppUserRole.customer
                ? 'customer'
                : 'vendor';
            await ref.read(appUpdateServiceProvider).promptUpdateIfAvailable(
                  context: context,
                  ref: ref,
                  appType: appType,
                );
            if (context.mounted) {
              McToast.showSuccess(context, 'Version check completed');
            }
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _SettingsTile(
          icon: Icons.phone_rounded,
          title: l10n.tr(
            'call_us_9767713692_028',
            defaultValue: 'Call Us 9767713692',
          ),
          onTap: () => ref
              .read(launcherServiceProvider)
              .callPhone(AppConstants.supportPhone),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SettingsTile(
          icon: Icons.palette_outlined,
          title: 'UI Component Showcase',
          onTap: () => context.push(RouteNames.designShowcasePath),
        ),
        const SizedBox(height: AppSpacing.lg),
        McSecondaryButton(
          label: l10n.tr('logout_027', defaultValue: 'Logout'),
          icon: Icons.logout_rounded,
          onPressed: () => ref.read(authControllerProvider.notifier).logout(),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.skyTint,
          child: Icon(icon, color: AppColors.primaryBlue, size: 20),
        ),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: subtitle != null ? Text(subtitle!) : null,
        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
        onTap: onTap,
      ),
    );
  }
}
