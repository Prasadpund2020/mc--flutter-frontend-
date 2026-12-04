import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/launcher_service.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/customer_providers.dart';

/// Inactive Customers follow-up screen replacing `inactive_user.html`.
class InactiveCustomersScreen extends ConsumerStatefulWidget {
  const InactiveCustomersScreen({super.key});

  @override
  ConsumerState<InactiveCustomersScreen> createState() =>
      _InactiveCustomersScreenState();
}

class _InactiveCustomersScreenState
    extends ConsumerState<InactiveCustomersScreen> {
  int _tabIndex = 0; // 0 = Regular, 1 = Event Organiser
  int _days = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final args = (
      days: _days,
      eventCustomer: _tabIndex == 1 ? 'yes' : 'no',
    );
    final asyncList = ref.watch(inactiveCustomersProvider(args));
    final launcher = ref.read(launcherServiceProvider);

    return McScaffold(
      title: l10n.tr('inactive_users_019', defaultValue: 'Inactive Users'),
      enableDrawer: true,
      actions: [
        PopupMenuButton<int>(
          icon: const Icon(Icons.filter_list_rounded, color: AppColors.surface),
          onSelected: (d) => setState(() => _days = d),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 10, child: Text('Inactive 10+ days')),
            PopupMenuItem(value: 20, child: Text('Inactive 20+ days')),
            PopupMenuItem(value: 30, child: Text('Inactive 30+ days')),
            PopupMenuItem(value: 60, child: Text('Inactive 60+ days')),
          ],
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: McSegmentedTabs(
              tabs: [
                l10n.tr('regular_customer_033', defaultValue: 'Regular Customer'),
                l10n.tr('event_organiser_034', defaultValue: 'Event Organiser'),
              ],
              selectedIndex: _tabIndex,
              onChanged: (i) => setState(() => _tabIndex = i),
            ),
          ),
          Expanded(
            child: asyncList.when(
              loading: () => const McLoadingShimmer(itemCount: 5, itemHeight: 74),
              error: (err, _) => McErrorView(
                message: extractErrorMessage(err),
                onRetry: () => ref.invalidate(inactiveCustomersProvider(args)),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return McEmptyState(
                    icon: Icons.verified_user_outlined,
                    title: 'All customers active!',
                    subtitle: 'No customers inactive for $_days+ days.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final c = items[index];
                    return Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        title: Text(c.name),
                        subtitle: Text(
                          'Last order: ${c.summary?.lastOrderDate ?? 'Never'} • Bal: ${c.summary?.bottleBalance ?? c.balanceCan}',
                        ),
                        trailing: c.contact != null && c.contact!.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.phone_rounded,
                                    color: AppColors.primaryBlue),
                                onPressed: () => launcher.callPhone(c.contact!),
                              )
                            : null,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
