import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

/// Primary 4-tab bottom navigation bar (`Customers`, `Daily Entries`, `Reports`, `Settings`).
class McBottomNav extends StatelessWidget {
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
  Widget build(BuildContext context) {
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
              firstTabLabel == 'Dashboard'
                  ? Icons.dashboard_outlined
                  : Icons.groups_outlined,
            ),
            selectedIcon: Icon(
              firstTabLabel == 'Dashboard'
                  ? Icons.dashboard_rounded
                  : Icons.groups_rounded,
              color: AppColors.primaryBlue,
            ),
            label: firstTabLabel,
          ),
          const NavigationDestination(
            icon: Icon(Icons.edit_calendar_outlined),
            selectedIcon: Icon(Icons.edit_calendar_rounded, color: AppColors.primaryBlue),
            label: 'Entries',
          ),
          const NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded, color: AppColors.primaryBlue),
            label: 'Reports',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded, color: AppColors.primaryBlue),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
