import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';

enum McBadgeTone { active, suspended, warning, info }

/// Rounded status pill (`● Active`, `Suspended`, `Pending`, etc.).
class McStatusBadge extends StatelessWidget {
  const McStatusBadge({
    super.key,
    required this.label,
    this.tone = McBadgeTone.active,
    this.showDot = true,
  });

  final String label;
  final McBadgeTone tone;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      McBadgeTone.active => (AppColors.activeGreen, AppColors.activeGreenBg),
      McBadgeTone.suspended => (AppColors.danger, AppColors.dangerBg),
      McBadgeTone.warning => (AppColors.warning, AppColors.warningBg),
      McBadgeTone.info => (AppColors.primaryBlue, AppColors.skyTint),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
