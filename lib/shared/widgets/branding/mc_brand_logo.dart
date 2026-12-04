import 'package:flutter/material.dart';
import '../../../app/config/app_constants.dart';
import '../../../app/theme/app_colors.dart';

/// Circular brand logo badge.
///
/// Renders `assets/images/logo.png` once provided by the user, and falls back
/// cleanly to a styled water-jar & calendar badge in the meantime.
class McBrandLogo extends StatelessWidget {
  const McBrandLogo({
    super.key,
    this.size = 84,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.06),
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.controlNavy.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          AppConstants.logoAssetPath,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Icon(
            Icons.water_drop_rounded,
            size: size * 0.52,
            color: AppColors.primaryBlue,
          ),
        ),
      ),
    );
  }
}
