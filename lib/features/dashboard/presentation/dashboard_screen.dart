import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../orders/presentation/orders_screen.dart';
import '../providers/dashboard_providers.dart';

/// Role-aware KPI Dashboard replacing `dashboard.html`.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _rangeIndex = 0; // 0: Today, 1: This Month, 2: Custom
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();

  void _selectRange(int index) {
    final now = DateTime.now();
    setState(() {
      _rangeIndex = index;
      if (index == 0) {
        _fromDate = now;
        _toDate = now;
      } else if (index == 1) {
        _fromDate = DateTime(now.year, now.month, 1);
        _toDate = now;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).role;
    final l10n = ref.watch(l10nProvider);
    final title = l10n.tr('dashboard', defaultValue: 'Dashboard');
    final languageButton = IconButton(
      tooltip: l10n.tr('change_language', defaultValue: 'Change Language'),
      icon: const Icon(Icons.translate_rounded, color: AppColors.surface),
      onPressed: () => LanguagePickerSheet.show(context),
    );

    if (role == AppUserRole.customer) {
      final customerDash = ref.watch(customerDashboardProvider);
      return McScaffold(
        title: title,
        actions: [languageButton],
        enableDrawer: true,
        bottomWidget: _BottomActionBar(
          primaryLabel: 'My Statement',
          primaryIcon: Icons.description_outlined,
          onPrimary: () => context.push(RouteNames.statementsPath),
          secondaryLabel: 'My Invoices',
          secondaryIcon: Icons.request_quote_outlined,
          onSecondary: () => context.push(RouteNames.invoicesPath),
        ),
        body: customerDash.when(
          loading: () => const McLoadingShimmer(itemCount: 4, itemHeight: 92),
          error: (err, _) => McErrorView(
            message: extractErrorMessage(err),
            onRetry: () => ref.invalidate(customerDashboardProvider),
          ),
          data: (d) {
            final isDue = d.pendingAmount > 0;
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(customerDashboardProvider),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                children: [
                  _HeroSummaryCard(
                    topLeftText: 'Welcome, ${d.name}',
                    topRightBadge: 'Bottle Balance: ${d.bottleBalance}',
                    mainLabel: isDue ? 'Pending Due' : 'Advance',
                    mainValue: Formatters.currency(
                      isDue ? d.pendingAmount : d.advanceAmount,
                    ),
                    leftSubLabel: 'Today Delivered',
                    leftSubValue: '${d.todayDeliveredQty.toInt()}',
                    rightSubLabel: 'Pending Orders',
                    rightSubValue: '${d.upcomingPendingOrders}',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Account Overview',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.controlNavy,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Bottle Balance',
                          value: '${d.bottleBalance}',
                          icon: Icons.water_drop_outlined,
                          cardColor: AppColors.skyTint,
                          accentColor: AppColors.primaryBlue,
                          valueColor: AppColors.controlNavy,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Today Delivered',
                          value: '${d.todayDeliveredQty.toInt()}',
                          icon: Icons.local_drink_outlined,
                          cardColor: const Color(0xFFF1F5F9),
                          accentColor: AppColors.primaryBlue,
                          valueColor: AppColors.controlNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Deposit Held',
                          value: Formatters.currency(d.totalDeposit),
                          icon: Icons.savings_outlined,
                          cardColor: AppColors.activeGreenBg.withValues(alpha: 0.55),
                          accentColor: AppColors.activeGreen,
                          valueColor: AppColors.activeGreen,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Dispensers',
                          value: '${d.totalDispenser}',
                          icon: Icons.water_damage_outlined,
                          cardColor: const Color(0xFFF1F5F9),
                          accentColor: AppColors.primaryBlue,
                          valueColor: AppColors.controlNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _DashboardStatTile(
                          label: isDue ? 'Pending Due' : 'Advance',
                          value: Formatters.currency(
                            isDue ? d.pendingAmount : d.advanceAmount,
                          ),
                          icon: Icons.currency_rupee_rounded,
                          cardColor: (isDue
                                  ? AppColors.dangerBg
                                  : AppColors.activeGreenBg)
                              .withValues(alpha: 0.55),
                          accentColor:
                              isDue ? AppColors.danger : AppColors.activeGreen,
                          valueColor:
                              isDue ? AppColors.danger : AppColors.activeGreen,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Pending Orders',
                          value: '${d.upcomingPendingOrders}',
                          icon: Icons.schedule_rounded,
                          cardColor: AppColors.warningBg.withValues(alpha: 0.65),
                          accentColor: AppColors.warning,
                          valueColor: AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    final query = DashboardRangeQuery(
      fromDate: Formatters.isoDate(_fromDate),
      toDate: Formatters.isoDate(_toDate),
    );
    final dashAsync = ref.watch(vendorDashboardProvider(query));

    return McScaffold(
      title: title,
      enableDrawer: true,
      actions: [
        languageButton,
        McHeaderQuickActions(
          items: [
            McHeaderActionItem(
              icon: Icons.person_add_alt_1_rounded,
              label: 'Customer',
              onTap: () => context.push(RouteNames.addCustomerPath),
            ),
            McHeaderActionItem(
              icon: Icons.add_shopping_cart_rounded,
              label: 'Order',
              onTap: () => OrderFormSheet.show(context),
            ),
            McHeaderActionItem(
              icon: Icons.payments_outlined,
              label: 'Payment',
              onTap: () => context.push(RouteNames.paymentsPath),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
      bottomWidget: _BottomActionBar(
        primaryLabel: 'GST Invoices',
        primaryIcon: Icons.request_quote_outlined,
        onPrimary: () => context.push(RouteNames.invoicesPath),
        secondaryLabel: 'Statements',
        secondaryIcon: Icons.description_outlined,
        onSecondary: () => context.push(RouteNames.statementsPath),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(vendorDashboardProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            McSegmentedTabs(
              tabs: const ['Today', 'This Month', 'Custom'],
              selectedIndex: _rangeIndex,
              onChanged: _selectRange,
            ),
            if (_rangeIndex == 2) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: McDateField(
                      label: 'From',
                      selectedDate: _fromDate,
                      onDateSelected: (d) => setState(() => _fromDate = d),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: McDateField(
                      label: 'To',
                      selectedDate: _toDate,
                      onDateSelected: (d) => setState(() => _toDate = d),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            dashAsync.when(
              loading: () =>
                  const McLoadingShimmer(itemCount: 5, itemHeight: 92),
              error: (err, _) => McErrorView(
                message: extractErrorMessage(err),
                onRetry: () => ref.invalidate(vendorDashboardProvider),
              ),
              data: (d) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HeroSummaryCard(
                    topLeftText: '${d.fromDate} → ${d.toDate}',
                    topRightBadge: 'Sold Qty: ${d.periodSoldQty.toInt()}',
                    mainLabel: 'Sales Amount',
                    mainValue: Formatters.currency(d.periodSaleAmount),
                    leftSubLabel: 'Received',
                    leftSubValue: Formatters.currency(d.periodPaymentReceived),
                    rightSubLabel: 'Expenses',
                    rightSubValue: Formatters.currency(d.periodExpenseAmount),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Overall Stock & Customers',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.controlNavy,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  Row(
                    children: [
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Active Customers',
                          value: '${d.totalActiveCustomers}',
                          icon: Icons.groups_outlined,
                          cardColor: const Color(0xFFF1F5F9),
                          accentColor: AppColors.primaryBlue,
                          valueColor: AppColors.controlNavy,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Current Stock',
                          value: '${d.totalCurrentStock}',
                          icon: Icons.inventory_2_outlined,
                          cardColor: const Color(0xFFF1F5F9),
                          accentColor: AppColors.primaryBlue,
                          valueColor: AppColors.controlNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Stock Sale Value',
                          value: Formatters.currency(d.stockSaleValue),
                          icon: Icons.sell_outlined,
                          cardColor: const Color(0xFFF1F5F9),
                          accentColor: AppColors.primaryBlue,
                          valueColor: AppColors.controlNavy,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Est. Stock Profit',
                          value: Formatters.currency(d.estimatedStockProfit),
                          icon: Icons.trending_up_rounded,
                          cardColor:
                              AppColors.activeGreenBg.withValues(alpha: 0.55),
                          accentColor: AppColors.activeGreen,
                          valueColor: AppColors.activeGreen,
                          labelColor: AppColors.activeGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Total Receivable',
                          value: Formatters.currency(d.overallPendingAmount),
                          icon: Icons.account_balance_wallet_outlined,
                          cardColor: AppColors.dangerBg.withValues(alpha: 0.55),
                          accentColor: AppColors.danger,
                          valueColor: AppColors.danger,
                          labelColor: AppColors.danger,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _DashboardStatTile(
                          label: 'Pending Orders Today',
                          value: '${d.todayPendingOrders}',
                          icon: Icons.schedule_rounded,
                          cardColor:
                              AppColors.warningBg.withValues(alpha: 0.65),
                          accentColor: AppColors.warning,
                          valueColor: AppColors.warning,
                          labelColor: AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroSummaryCard extends StatelessWidget {
  const _HeroSummaryCard({
    required this.topLeftText,
    required this.topRightBadge,
    required this.mainLabel,
    required this.mainValue,
    required this.leftSubLabel,
    required this.leftSubValue,
    required this.rightSubLabel,
    required this.rightSubValue,
  });

  final String topLeftText;
  final String topRightBadge;
  final String mainLabel;
  final String mainValue;
  final String leftSubLabel;
  final String leftSubValue;
  final String rightSubLabel;
  final String rightSubValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg + 2),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.2),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  topLeftText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.surface.withValues(alpha: 0.88),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 4,
                  vertical: AppSpacing.xs + 1,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  topRightBadge,
                  style: const TextStyle(
                    color: AppColors.surface,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            mainLabel,
            style: TextStyle(
              color: AppColors.surface.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            mainValue,
            style: const TextStyle(
              color: AppColors.surface,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
          const SizedBox(height: AppSpacing.md + 2),
          Divider(
            height: 1,
            color: AppColors.surface.withValues(alpha: 0.18),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _HeroMetricBox(
                  label: leftSubLabel,
                  value: leftSubValue,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _HeroMetricBox(
                  label: rightSubLabel,
                  value: rightSubValue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMetricBox extends StatelessWidget {
  const _HeroMetricBox({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.surface.withValues(alpha: 0.82),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.surface,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardStatTile extends StatelessWidget {
  const _DashboardStatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.cardColor,
    required this.accentColor,
    required this.valueColor,
    this.labelColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color cardColor;
  final Color accentColor;
  final Color valueColor;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accentColor, size: 17),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: labelColor ?? AppColors.slate,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: valueColor,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  const _BottomActionBar({
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.secondaryIcon,
    required this.onSecondary,
  });

  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final IconData secondaryIcon;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm + 2,
            AppSpacing.lg,
            AppSpacing.sm + 2,
          ),
          child: Row(
            children: [
              Expanded(
                child: McPrimaryButton(
                  label: primaryLabel,
                  icon: primaryIcon,
                  onPressed: onPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: McSecondaryButton(
                  label: secondaryLabel,
                  icon: secondaryIcon,
                  onPressed: onSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
