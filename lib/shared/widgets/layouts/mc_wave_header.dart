import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/config/app_constants.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../branding/mc_brand_logo.dart';

/// Auth hero header with blue gradient wave and centered brand badge.
class McWaveHeroHeader extends StatelessWidget {
  const McWaveHeroHeader({
    super.key,
    this.title = AppConstants.appName,
    this.tagline = AppConstants.appTagline,
    this.logoSize = 84,
    this.compact = false,
  });

  final String title;
  final String tagline;
  final double logoSize;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final topPadding = MediaQuery.paddingOf(context).top;

    return ClipPath(
      clipper: _BottomWaveClipper(depth: compact ? 18 : 26),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          topPadding + (compact ? AppSpacing.lg : AppSpacing.xl),
          AppSpacing.xl,
          compact ? AppSpacing.xl + 14 : AppSpacing.xxl + 18,
        ),
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            McBrandLogo(size: logoSize),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: textTheme.headlineMedium?.copyWith(
                color: AppColors.surface,
                letterSpacing: -0.3,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              tagline,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.surface.withValues(alpha: 0.9),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Inner-screen curved blue AppBar matching the Proposed UI mockups.
class McWaveAppBar extends StatelessWidget {
  const McWaveAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions = const [],
    this.bottomChild,
  });

  final String title;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? bottomChild;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final textTheme = Theme.of(context).textTheme;

    return ClipPath(
      clipper: const _BottomWaveClipper(depth: 14),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.sm,
          topPadding + AppSpacing.sm,
          AppSpacing.sm,
          bottomChild != null ? AppSpacing.lg + 10 : AppSpacing.md + 10,
        ),
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (leading != null)
                  leading!
                else if ((GoRouter.maybeOf(context)?.canPop() ?? false) ||
                    Navigator.canPop(context))
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.surface,
                    ),
                    onPressed: () {
                      final router = GoRouter.maybeOf(context);
                      if (router != null && router.canPop()) {
                        router.pop();
                      } else {
                        Navigator.maybePop(context);
                      }
                    },
                  )
                else
                  const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.surface,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ...actions,
              ],
            ),
            if (bottomChild != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: bottomChild!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BottomWaveClipper extends CustomClipper<Path> {
  const _BottomWaveClipper({this.depth = 20});

  final double depth;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height - depth)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height,
        size.width * 0.5,
        size.height - (depth * 0.45),
      )
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height - depth,
        size.width,
        size.height - (depth * 0.35),
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant _BottomWaveClipper oldClipper) =>
      oldClipper.depth != depth;
}
