import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';

/// Dark navy bottom summary card (`Total`, `Balance`, `+` action) from Daily Entries UI.
class McFabSummaryBar extends StatelessWidget {
  const McFabSummaryBar({
    super.key,
    required this.totalLabel,
    required this.totalValue,
    required this.balanceLabel,
    required this.balanceValue,
    this.onAddPressed,
    this.leadingIcon = Icons.local_drink_rounded,
  });

  final String totalLabel;
  final String totalValue;
  final String balanceLabel;
  final String balanceValue;
  final VoidCallback? onAddPressed;
  final IconData leadingIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.controlNavy,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.controlNavy.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(leadingIcon, color: AppColors.surface, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _MetricColumn(label: totalLabel, value: totalValue),
          ),
          Expanded(
            child: _MetricColumn(label: balanceLabel, value: balanceValue),
          ),
          if (onAddPressed != null)
            Material(
              color: AppColors.primaryBlue,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onAddPressed,
                customBorder: const CircleBorder(),
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(Icons.add_rounded, color: AppColors.surface, size: 24),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.surface.withValues(alpha: 0.72),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.numeric(
            fontSize: 20,
            color: AppColors.surface,
          ),
        ),
      ],
    );
  }
}
