import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/route_models.dart';
import '../providers/route_providers.dart';

/// Delivery Routes list & CRUD screen replacing `route.html`.
class RoutesScreen extends ConsumerWidget {
  const RoutesScreen({super.key});

  Future<void> _showRouteDialog(
    BuildContext context,
    WidgetRef ref, {
    RouteItem? existing,
  }) async {
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => _RouteNameDialog(
        initialName: existing?.name ?? '',
        isEdit: existing != null,
      ),
    );

    if (name != null && context.mounted) {
      final ctrl = ref.read(routeControllerProvider.notifier);
      final ok = existing == null
          ? await ctrl.createRoute(name: name)
          : await ctrl.updateRoute(existing.routeId, name: name);
      if (context.mounted && ok) {
        McToast.showSuccess(
          context,
          existing == null ? 'Route created' : 'Route updated',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final routesAsync = ref.watch(routesListProvider);

    return McScaffold(
      title: l10n.tr('routes_153', defaultValue: 'Routes'),
      enableDrawer: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.add_circle_outline_rounded,
              color: AppColors.surface),
          onPressed: () => _showRouteDialog(context, ref),
        ),
      ],
      body: routesAsync.when(
        loading: () => const McLoadingShimmer(itemCount: 4, itemHeight: 74),
        error: (err, _) => McErrorView(
          message: extractErrorMessage(err),
          onRetry: () => ref.invalidate(routesListProvider),
        ),
        data: (routes) {
          if (routes.isEmpty) {
            return McEmptyState(
              icon: Icons.alt_route_rounded,
              title: 'No delivery routes yet',
              subtitle: 'Group customers by area or sequence for daily rounds.',
              actionLabel: 'Add Route',
              onAction: () => _showRouteDialog(context, ref),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: routes.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final r = routes[index];
              return Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.skyTint,
                    child: Icon(Icons.alt_route_rounded,
                        color: AppColors.primaryBlue),
                  ),
                  title: Text(
                    r.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Text('${r.customerCount} customer(s)'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (val) async {
                      if (val == 'open') {
                        context.push(
                          '${RouteNames.routeSheetPath}?id=${r.routeId}&name=${Uri.encodeComponent(r.name)}',
                        );
                      } else if (val == 'edit') {
                        _showRouteDialog(context, ref, existing: r);
                      } else if (val == 'delete') {
                        await ref
                            .read(routeControllerProvider.notifier)
                            .deleteRoute(r.routeId);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'open', child: Text('Delivery Sheet')),
                      PopupMenuItem(value: 'edit', child: Text('Rename')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete',
                            style: TextStyle(color: AppColors.danger)),
                      ),
                    ],
                  ),
                  onTap: () => context.push(
                    '${RouteNames.routeSheetPath}?id=${r.routeId}&name=${Uri.encodeComponent(r.name)}',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _RouteNameDialog extends StatefulWidget {
  const _RouteNameDialog({
    required this.initialName,
    required this.isEdit,
  });

  final String initialName;
  final bool isEdit;

  @override
  State<_RouteNameDialog> createState() => _RouteNameDialogState();
}

class _RouteNameDialogState extends State<_RouteNameDialog> {
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEdit ? 'Edit Route' : 'Add New Route'),
      content: McTextField(
        controller: _nameCtrl,
        hintText: 'Route Name',
        prefixIcon: Icons.alt_route_rounded,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameCtrl.text.trim();
            if (name.isNotEmpty) Navigator.pop(context, name);
          },
          child: Text(widget.isEdit ? 'Save' : 'Create'),
        ),
      ],
    );
  }
}
