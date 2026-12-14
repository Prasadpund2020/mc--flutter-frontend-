import 'package:flutter/material.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../branding/mc_brand_logo.dart';

/// Drawer entry supporting both direct links and expandable submenu children (`menu.js`).
class McDrawerItem {
  const McDrawerItem({
    required this.icon,
    required this.label,
    this.onTap,
    this.badgeText,
    this.badgeIsAlert = false,
    this.children = const [],
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? badgeText;
  final bool badgeIsAlert;
  final List<McDrawerSubItem> children;
}

class McDrawerSubItem {
  const McDrawerSubItem({
    required this.label,
    required this.onTap,
    this.badgeText,
    this.badgeIsAlert = false,
  });

  final String label;
  final VoidCallback onTap;
  final String? badgeText;
  final bool badgeIsAlert;
}

/// Role-scoped side navigation drawer matching legacy `js/menu.js` with modern UI.
class McAppDrawer extends StatelessWidget {
  const McAppDrawer({
    super.key,
    required this.displayName,
    required this.role,
    required this.items,
    required this.onLogout,
    this.avatarUrl,
    this.onProfileTap,
    this.onCallUs,
    this.callUsLabel = 'Call Us',
    this.logoutLabel = 'Logout',
  });

  final String displayName;
  final AppUserRole role;
  final List<McDrawerItem> items;
  final VoidCallback onLogout;
  final String? avatarUrl;
  final VoidCallback? onProfileTap;
  final VoidCallback? onCallUs;
  final String callUsLabel;
  final String logoutLabel;

  String get _roleBadge => switch (role) {
        AppUserRole.vendor => 'Vendor Account',
        AppUserRole.driver => 'Driver Account',
        AppUserRole.customer => 'Customer Account',
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Drawer(
      backgroundColor: AppColors.surface,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(gradient: AppColors.headerGradient),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onProfileTap == null
                    ? null
                    : () {
                        Scaffold.maybeOf(context)?.closeDrawer();
                        onProfileTap!();
                      },
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    MediaQuery.paddingOf(context).top + AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Row(
                    children: [
                      if (avatarUrl != null && avatarUrl!.isNotEmpty)
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.skyTint,
                          backgroundImage: NetworkImage(avatarUrl!),
                        )
                      else
                        const McBrandLogo(size: 56),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.surface,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusPill,
                                ),
                              ),
                              child: Text(
                                _roleBadge,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.surface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onProfileTap != null)
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.surface.withValues(alpha: 0.85),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              itemCount: items.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: AppColors.background),
              itemBuilder: (context, index) {
                final item = items[index];
                if (item.children.isNotEmpty) {
                  return Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      leading:
                          Icon(item.icon, color: AppColors.primaryBlue, size: 22),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(item.label, style: textTheme.bodyLarge),
                          ),
                          if (item.badgeText != null)
                            _DrawerBadge(
                              text: item.badgeText!,
                              isAlert: item.badgeIsAlert,
                            ),
                        ],
                      ),
                      children: item.children.map((sub) {
                        return ListTile(
                          contentPadding: const EdgeInsets.only(
                            left: 56,
                            right: AppSpacing.lg,
                          ),
                          dense: true,
                          title: Text(sub.label, style: textTheme.bodyMedium),
                          trailing: sub.badgeText != null
                              ? _DrawerBadge(
                                  text: sub.badgeText!,
                                  isAlert: sub.badgeIsAlert,
                                )
                              : null,
                          onTap: () {
                            Scaffold.maybeOf(context)?.closeDrawer();
                            sub.onTap();
                          },
                        );
                      }).toList(),
                    ),
                  );
                }

                return ListTile(
                  leading:
                      Icon(item.icon, color: AppColors.primaryBlue, size: 22),
                  title: Text(item.label, style: textTheme.bodyLarge),
                  trailing: item.badgeText != null
                      ? _DrawerBadge(
                          text: item.badgeText!,
                          isAlert: item.badgeIsAlert,
                        )
                      : null,
                  onTap: () {
                    Scaffold.maybeOf(context)?.closeDrawer();
                    item.onTap?.call();
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Scaffold.maybeOf(context)?.closeDrawer();
                      onLogout();
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: Text(
                      logoutLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                if (onCallUs != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  InkWell(
                    onTap: () {
                      Scaffold.maybeOf(context)?.closeDrawer();
                      onCallUs!();
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.phone_rounded,
                            size: 14,
                            color: AppColors.primaryBlue,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            callUsLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryBlue,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.primaryBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerBadge extends StatelessWidget {
  const _DrawerBadge({
    required this.text,
    required this.isAlert,
  });

  final String text;
  final bool isAlert;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: isAlert ? AppColors.dangerBg : AppColors.skyTint,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isAlert ? AppColors.danger : AppColors.primaryBlue,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
