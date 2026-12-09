import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/launcher_service.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../shared/widgets/dialogs/language_picker_sheet.dart';
import '../../shared/widgets/layouts/mc_app_drawer.dart';
import '../config/app_constants.dart';
import 'route_names.dart';
import 'session_notifier.dart';

/// Builds the role-scoped navigation drawer for both main tabs and sidebar section screens.
final appDrawerBuilderProvider = Provider<
    Widget Function(
      BuildContext context,
      GlobalKey<ScaffoldState> scaffoldKey, {
      void Function(int branchIndex)? onSelectBranch,
    })>((ref) {
  return (context, scaffoldKey, {onSelectBranch}) {
    final session = ref.watch(sessionProvider);
    final l10n = ref.watch(l10nProvider);
    final role = session.role;
    final usage = session.usage;
    final isVendor = role == AppUserRole.vendor;
    final isDriver = role == AppUserRole.driver;
    final isCustomer = role == AppUserRole.customer;
    final proBadge = (usage?.showProLock ?? true) ? 'Pro' : null;
    final daysBadge = usage == null
        ? null
        : (usage.isExpired ? 'Expired' : '${usage.daysRemaining}d left');

    Future<void> afterDrawerClose(VoidCallback action) async {
      final wasOpen = scaffoldKey.currentState?.isDrawerOpen ?? false;
      scaffoldKey.currentState?.closeDrawer();
      if (wasOpen && !MediaQuery.disableAnimationsOf(context)) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (context.mounted) action();
    }

    void goBranch(int index, String fallbackPath) {
      if (onSelectBranch != null) {
        onSelectBranch(index);
      } else {
        afterDrawerClose(() => GoRouter.maybeOf(context)?.go(fallbackPath));
      }
    }

    void openSection(String path) {
      afterDrawerClose(() => GoRouter.maybeOf(context)?.go(path));
    }

    return McAppDrawer(
      displayName: session.displayName,
      role: role,
      logoutLabel: l10n.tr('logout_027', defaultValue: 'Logout'),
      onLogout: () => ref.read(authControllerProvider.notifier).logout(),
      items: [
        McDrawerItem(
          icon: Icons.dashboard_outlined,
          label: l10n.tr('dashboard', defaultValue: 'Dashboard'),
          onTap: () => openSection(RouteNames.dashboardPath),
        ),
        McDrawerItem(
          icon: Icons.credit_card_outlined,
          label: l10n.tr('cards_001', defaultValue: 'Cards'),
          onTap: () => goBranch(1, RouteNames.dailyEntriesPath),
        ),
        if (isVendor)
          McDrawerItem(
            icon: Icons.alt_route_rounded,
            label: l10n.tr('routes_153', defaultValue: 'Routes'),
            badgeText: '${usage?.routesUsed ?? 0}',
            onTap: () => openSection(RouteNames.routesPath),
          ),
        if (isVendor)
          McDrawerItem(
            icon: Icons.water_drop_outlined,
            label: l10n.tr('my_products_003', defaultValue: 'My Products'),
            onTap: () => openSection(RouteNames.productsPath),
          ),
        if (isVendor || isDriver)
          McDrawerItem(
            icon: Icons.groups_outlined,
            label: l10n.tr('customers_002', defaultValue: 'Customers'),
            badgeText: '${usage?.totalCustomersUsed ?? 0}',
            onTap: () => goBranch(0, RouteNames.customersPath),
          ),
        if (isVendor)
          McDrawerItem(
            icon: Icons.local_shipping_outlined,
            label: l10n.tr('drivers_004', defaultValue: 'Drivers'),
            badgeText: '${usage?.driversUsed ?? 0}',
            children: [
              McDrawerSubItem(
                label: l10n.tr('add_driver_183', defaultValue: 'Add Driver'),
                badgeText: '${usage?.driversUsed ?? 0}',
                onTap: () => openSection(RouteNames.driversPath),
              ),
              McDrawerSubItem(
                label: 'Driver Payment',
                onTap: () => openSection(RouteNames.driversPath),
              ),
            ],
          ),
        McDrawerItem(
          icon: Icons.payments_outlined,
          label: isDriver
              ? 'Payment Collected'
              : (isCustomer
                  ? 'My Payments'
                  : l10n.tr(
                      'collect_payment_165',
                      defaultValue: 'Collect Payment',
                    )),
          onTap: () => openSection(
            isVendor
                ? RouteNames.driverCollectionsPath
                : RouteNames.paymentsPath,
          ),
        ),
        McDrawerItem(
          icon: Icons.receipt_long_outlined,
          label: l10n.tr('orders_005', defaultValue: 'Orders'),
          children: [
            McDrawerSubItem(
              label: l10n.tr(
                'upcoming_order_s_096',
                defaultValue: "Upcoming Order's",
              ),
              onTap: () => openSection('${RouteNames.ordersPath}?mode=upcoming'),
            ),
            McDrawerSubItem(
              label: l10n.tr('past_order_s_151', defaultValue: "Past Order's"),
              onTap: () => openSection('${RouteNames.ordersPath}?mode=past'),
            ),
          ],
        ),
        if (isVendor)
          McDrawerItem(
            icon: Icons.account_balance_wallet_outlined,
            label: l10n.tr('payment_006', defaultValue: 'Payment'),
            children: [
              McDrawerSubItem(
                label: l10n.tr('payment_006', defaultValue: 'Payment'),
                onTap: () => openSection(RouteNames.paymentsPath),
              ),
              McDrawerSubItem(
                label: l10n.tr('edit_payment_110', defaultValue: 'Edit Payment'),
                onTap: () => openSection('${RouteNames.paymentsPath}?status=all'),
              ),
            ],
          ),
        if (isVendor)
          McDrawerItem(
            icon: Icons.bar_chart_outlined,
            label: l10n.tr('reports_010', defaultValue: 'Reports'),
            children: [
              McDrawerSubItem(
                label: l10n.tr('daily_report_011', defaultValue: 'Daily Report'),
                onTap: () => goBranch(2, RouteNames.reportsPath),
              ),
              McDrawerSubItem(
                label: l10n.tr(
                  'date_wise_report_012',
                  defaultValue: 'Date Wise Report',
                ),
                onTap: () => goBranch(2, RouteNames.reportsPath),
              ),
              McDrawerSubItem(
                label: l10n.tr(
                  'daily_payment_report_015',
                  defaultValue: 'Daily Payment Report',
                ),
                onTap: () => goBranch(2, RouteNames.reportsPath),
              ),
              McDrawerSubItem(
                label: l10n.tr(
                  'date_wise_payment_report_016',
                  defaultValue: 'Date Wise Payment Report',
                ),
                onTap: () => goBranch(2, RouteNames.reportsPath),
              ),
            ],
          ),
        if (isVendor)
          McDrawerItem(
            icon: Icons.assignment_ind_outlined,
            label: l10n.tr('driver_reports', defaultValue: 'Driver Reports'),
            children: [
              McDrawerSubItem(
                label: l10n.tr(
                  'daily_driver_report_169',
                  defaultValue: 'Daily Driver Report',
                ),
                onTap: () => goBranch(2, RouteNames.reportsPath),
              ),
              McDrawerSubItem(
                label: l10n.tr(
                  'date_wise_driver_report_170',
                  defaultValue: 'Date Wise Driver Report',
                ),
                onTap: () => goBranch(2, RouteNames.reportsPath),
              ),
              McDrawerSubItem(
                label: l10n.tr(
                  'daily_received_payment_report_171',
                  defaultValue: 'Daily Received Payment Report',
                ),
                onTap: () => goBranch(2, RouteNames.reportsPath),
              ),
              McDrawerSubItem(
                label: l10n.tr(
                  'date_wise_received_payment_report_172',
                  defaultValue: 'Date Wise Received Payment Report',
                ),
                onTap: () => goBranch(2, RouteNames.reportsPath),
              ),
            ],
          ),
        if (isVendor || isCustomer)
          McDrawerItem(
            icon: Icons.request_quote_outlined,
            label: l10n.tr('invoice_017', defaultValue: 'Invoice'),
            badgeText: isVendor ? proBadge : null,
            badgeIsAlert: true,
            onTap: () => openSection(RouteNames.invoicesPath),
          ),
        if (isVendor || isCustomer)
          McDrawerItem(
            icon: Icons.description_outlined,
            label: l10n.tr('statement_018', defaultValue: 'Statement'),
            badgeText: isVendor ? proBadge : null,
            badgeIsAlert: true,
            onTap: () => openSection(RouteNames.statementsPath),
          ),
        McDrawerItem(
          icon: Icons.apps_rounded,
          label: l10n.tr('more', defaultValue: 'More'),
          children: [
            if (isVendor) ...[
              McDrawerSubItem(
                label: 'Expenses',
                onTap: () => openSection(RouteNames.expensesPath),
              ),
              McDrawerSubItem(
                label: l10n.tr('dispensers_008', defaultValue: 'Dispensers'),
                onTap: () => openSection(RouteNames.dispensersPath),
              ),
              McDrawerSubItem(
                label: l10n.tr('deposit_009', defaultValue: 'Deposit'),
                onTap: () => openSection(RouteNames.depositsPath),
              ),
            ],
            McDrawerSubItem(
              label: l10n.tr('notification_208', defaultValue: 'Notification'),
              onTap: () => openSection(RouteNames.notificationsPath),
            ),
            if (!isCustomer)
              McDrawerSubItem(
                label: l10n.tr(
                  'inactive_users_019',
                  defaultValue: 'Inactive Users',
                ),
                badgeText: isVendor ? proBadge : null,
                badgeIsAlert: true,
                onTap: () => openSection(RouteNames.inactiveCustomersPath),
              ),
            McDrawerSubItem(
              label: l10n.tr('rate_us_023', defaultValue: 'Rate Us'),
              onTap: () => afterDrawerClose(
                () => ref.read(launcherServiceProvider).openExternalUrl(
                      'https://play.google.com/store/apps/details?id=com.vendor.watervans',
                    ),
              ),
            ),
            McDrawerSubItem(
              label: l10n.tr('how_to_use_024', defaultValue: 'How to Use'),
              onTap: () => openSection(RouteNames.tutorialsPath),
            ),
          ],
        ),
        McDrawerItem(
          icon: Icons.person_outline_rounded,
          label: l10n.tr('profile', defaultValue: 'Profile'),
          children: [
            if (isVendor)
              McDrawerSubItem(
                label: l10n.tr('edit_profile_021', defaultValue: 'Edit Profile'),
                onTap: () => openSection(RouteNames.editProfilePath),
              ),
            McDrawerSubItem(
              label: l10n.tr(
                'update_password_title',
                defaultValue: 'Update Password',
              ),
              onTap: () => openSection(RouteNames.changePasswordPath),
            ),
          ],
        ),
        if (isVendor)
          McDrawerItem(
            icon: Icons.workspace_premium_outlined,
            label: (usage?.isFree ?? true)
                ? l10n.tr('switch_to_pro_025', defaultValue: 'Switch to Pro')
                : l10n.tr('renew_026', defaultValue: 'Renew'),
            badgeText: daysBadge,
            badgeIsAlert: usage?.isExpired ?? false,
            onTap: () => openSection(RouteNames.subscriptionPlansPath),
          ),
        McDrawerItem(
          icon: Icons.translate_rounded,
          label: l10n.tr('change_language', defaultValue: 'Change Language'),
          onTap: () => afterDrawerClose(
            () => LanguagePickerSheet.show(context),
          ),
        ),
        McDrawerItem(
          icon: Icons.phone_in_talk_outlined,
          label: l10n.tr(
            'call_us_9767713692_028',
            defaultValue: 'Call Us 9767713692',
          ),
          onTap: () => ref
              .read(launcherServiceProvider)
              .callPhone(AppConstants.supportPhone),
        ),
      ],
    );
  };
});
