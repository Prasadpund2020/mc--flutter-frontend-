import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/network/api_exception.dart';

/// Consistent snackbar helper for success, warning, and error feedback.
class McToast {
  const McToast._();

  static bool isPlanLimitError(Object error, String message) {
    if (error is ApiException && error.type == ApiErrorType.forbidden) {
      return true;
    }
    final lower = message.toLowerCase();
    return lower.contains('plan limit') ||
        lower.contains('plan is expired') ||
        lower.contains('cannot add more than') ||
        lower.contains('cannot assign more than');
  }

  /// Shows an upgrade dialog when blocked by a subscription plan limit (HTTP 403),
  /// otherwise falls back to [showError].
  static Future<void> showPlanAwareError(
    BuildContext context, {
    required Object error,
    required String message,
  }) async {
    if (!isPlanLimitError(error, message)) {
      showError(context, message);
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.workspace_premium_rounded, color: AppColors.warning),
            SizedBox(width: AppSpacing.sm),
            Expanded(child: Text('Plan Limit Reached')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Upgrade your plan to unlock higher limits.',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedText,
                  ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              GoRouter.maybeOf(context)?.go(RouteNames.subscriptionPlansPath);
            },
            icon: const Icon(Icons.upgrade_rounded, size: 18),
            label: const Text('View Plans'),
          ),
        ],
      ),
    );
  }

  static void showSuccess(BuildContext context, String message) {
    _show(context, message, AppColors.activeGreen, Icons.check_circle_rounded);
  }

  static void showError(BuildContext context, String message) {
    _show(context, message, AppColors.danger, Icons.error_rounded);
  }

  static void showInfo(BuildContext context, String message) {
    _show(context, message, AppColors.controlNavy, Icons.info_rounded);
  }

  static void _show(
    BuildContext context,
    String message,
    Color bgColor,
    IconData icon,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          content: Row(
            children: [
              Icon(icon, color: AppColors.surface, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.surface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
