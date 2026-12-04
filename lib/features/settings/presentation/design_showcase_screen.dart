import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../shared/widgets/mc_widgets.dart';

/// Interactive showcase verifying all Phase 1 Design System components.
class DesignShowcaseScreen extends StatefulWidget {
  const DesignShowcaseScreen({super.key});

  @override
  State<DesignShowcaseScreen> createState() => _DesignShowcaseScreenState();
}

class _DesignShowcaseScreenState extends State<DesignShowcaseScreen> {
  int _tabIndex = 0;
  DateTime _selectedDate = DateTime.now();
  String? _selectedProduct = 'Normal 20 Ltr Jar';

  @override
  Widget build(BuildContext context) {
    return McScaffold(
      title: 'UI Components',
      bottomWidget: const McFabSummaryBar(
        totalLabel: 'Total',
        totalValue: '2',
        balanceLabel: 'Balance',
        balanceValue: '150',
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          McSegmentedTabs(
            tabs: const ['Daily', 'Monthly', 'Custom'],
            selectedIndex: _tabIndex,
            onChanged: (idx) => setState(() => _tabIndex = idx),
          ),
          const SizedBox(height: AppSpacing.lg),
          const McCustomerCard(
            name: 'Ali Mohammed',
            phone: '9876543210',
            isActive: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          const McCustomerCard(
            name: 'Ramesh Kumar',
            phone: '8765432109',
            isActive: true,
          ),
          const SizedBox(height: AppSpacing.lg),
          McPhoneField(
            hintText: 'Enter mobile number',
            onActionTap: () => McToast.showInfo(context, 'Contact picker ready in Phase 4'),
          ),
          const SizedBox(height: AppSpacing.md),
          McDateField(
            selectedDate: _selectedDate,
            onDateSelected: (date) => setState(() => _selectedDate = date),
          ),
          const SizedBox(height: AppSpacing.md),
          McDropdownField<String>(
            hintText: 'Select product',
            prefixIcon: Icons.inventory_2_outlined,
            value: _selectedProduct,
            items: const [
              DropdownMenuItem(value: 'Normal 20 Ltr Jar', child: Text('Normal 20 Ltr Jar')),
              DropdownMenuItem(value: 'Cool 20 Ltr Jar', child: Text('Cool 20 Ltr Jar')),
            ],
            onChanged: (v) => setState(() => _selectedProduct = v),
          ),
          const SizedBox(height: AppSpacing.lg),
          const McKpiCard(
            label: 'Total Sold',
            value: '750',
            icon: Icons.water_drop_rounded,
            accentColor: AppColors.primaryBlue,
          ),
          const SizedBox(height: AppSpacing.sm),
          McReportListTile(
            dateLabel: '2026-12-03',
            title: 'Daily Report',
            onDownload: () => McToast.showSuccess(context, 'PDF export ready in Phase 7'),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
