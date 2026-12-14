import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../feedback/mc_status_badge.dart';

/// Customer list row card matching Proposed UI (pastel monogram, phone, `● Active >`).
class McCustomerCard extends StatelessWidget {
  const McCustomerCard({
    super.key,
    required this.name,
    required this.phone,
    this.isActive = true,
    this.positionNumber,
    this.onPositionTap,
    this.onTap,
  });

  final String name;
  final String phone;
  final bool isActive;
  final int? positionNumber;
  final VoidCallback? onPositionTap;
  final VoidCallback? onTap;

  static const List<(Color bg, Color fg)> _avatarPalettes = [
    (Color(0xFFE0EBFF), Color(0xFF1D4ED8)),
    (Color(0xFFFEE2E2), Color(0xFFB91C1C)),
    (Color(0xFFE0F2FE), Color(0xFF0369A1)),
    (Color(0xFFFEF3C7), Color(0xFFB45309)),
    (Color(0xFFEDE9FE), Color(0xFF6D28D9)),
    (Color(0xFFDCFCE7), Color(0xFF15803D)),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = _avatarPalettes[name.hashCode.abs() % _avatarPalettes.length];

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md + 2,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              if (positionNumber != null) ...[
                Semantics(
                  button: onPositionTap != null,
                  label: 'Position $positionNumber',
                  child: Tooltip(
                    message: onPositionTap != null ? 'Tap to move position' : '',
                    child: InkWell(
                      onTap: onPositionTap,
                      borderRadius: BorderRadius.circular(14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        child: Center(
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 30),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.skyTint,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.primaryBlue
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$positionNumber',
                              style: const TextStyle(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              CircleAvatar(
                radius: 22,
                backgroundColor: palette.$1,
                child: Text(
                  Formatters.initials(name),
                  style: TextStyle(
                    color: palette.$2,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: textTheme.titleMedium?.copyWith(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Formatters.indianPhone(phone),
                      style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              McStatusBadge(
                label: isActive ? 'Active' : 'Inactive',
                tone: isActive ? McBadgeTone.active : McBadgeTone.suspended,
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedText,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
