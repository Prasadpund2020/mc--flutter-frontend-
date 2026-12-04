import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';

/// Downloadable report or document card matching Reports `Recent Reports` UI.
class McReportListTile extends StatelessWidget {
  const McReportListTile({
    super.key,
    required this.dateLabel,
    required this.title,
    this.onTap,
    this.onDownload,
  });

  final String dateLabel;
  final String title;
  final VoidCallback? onTap;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap ?? onDownload,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.skyTint,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
                ),
                child: const Icon(
                  Icons.description_outlined,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateLabel,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.mutedText),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
              if (onDownload != null)
                IconButton(
                  onPressed: onDownload,
                  icon: const Icon(
                    Icons.file_download_outlined,
                    color: AppColors.primaryBlue,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
