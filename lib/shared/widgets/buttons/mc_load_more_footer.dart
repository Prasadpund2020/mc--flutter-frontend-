import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import 'mc_secondary_button.dart';

/// Reusable pagination footer showing `Showing X of Y` and a `Load More` button.
class McLoadMoreFooter extends StatelessWidget {
  const McLoadMoreFooter({
    super.key,
    required this.loadedCount,
    required this.totalCount,
    required this.isLoading,
    required this.onLoadMore,
    this.label = 'Load More',
  });

  final int loadedCount;
  final int totalCount;
  final bool isLoading;
  final VoidCallback onLoadMore;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        children: [
          Text(
            'Showing $loadedCount of $totalCount',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.mutedText,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          McSecondaryButton(
            label: isLoading ? 'Loading...' : label,
            icon: isLoading ? null : Icons.expand_more_rounded,
            onPressed: isLoading ? null : onLoadMore,
          ),
        ],
      ),
    );
  }
}
