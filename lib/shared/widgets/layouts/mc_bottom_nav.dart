import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/localization/app_localizations.dart';

/// Primary 4-tab bottom navigation bar (`Customers`, `Cards`, `Reports`, `Settings`).
class McBottomNav extends ConsumerWidget {
  const McBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.firstTabLabel = 'Customers',
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final String firstTabLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final isDashboardFirst = firstTabLabel == 'Dashboard';
    final translatedFirstLabel = isDashboardFirst
        ? l10n.tr('nav_dashboard', defaultValue: 'Dashboard')
        : l10n.tr('nav_customers', defaultValue: 'Customers');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.controlNavy.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.skyTint,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: Icon(
              isDashboardFirst
                  ? Icons.dashboard_outlined
                  : Icons.groups_outlined,
            ),
            selectedIcon: Icon(
              isDashboardFirst
                  ? Icons.dashboard_rounded
                  : Icons.groups_rounded,
              color: AppColors.primaryBlue,
            ),
            label: translatedFirstLabel,
          ),
          NavigationDestination(
            icon: const Icon(Icons.credit_card_outlined),
            selectedIcon: const Icon(
              Icons.credit_card_rounded,
              color: AppColors.primaryBlue,
            ),
            label: l10n.tr('nav_cards', defaultValue: 'Cards'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(
              Icons.bar_chart_rounded,
              color: AppColors.primaryBlue,
            ),
            label: l10n.tr('nav_reports', defaultValue: 'Reports'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(
              Icons.settings_rounded,
              color: AppColors.primaryBlue,
            ),
            label: l10n.tr('nav_settings', defaultValue: 'Settings'),
          ),
        ],
      ),
    );
  }
}
