import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../customers/providers/customer_providers.dart';
import '../data/models/route_models.dart';
import '../providers/route_providers.dart';

/// Route Customer Delivery Sheet & drag-and-drop reorder screen (`route_customer.html`).
class RouteDeliverySheetScreen extends ConsumerWidget {
  const RouteDeliverySheetScreen({
    super.key,
    required this.routeId,
    required this.routeName,
  });

  final int routeId;
  final String routeName;

  Future<void> _addCustomerDialog(
    BuildContext context,
    WidgetRef ref,
    List<RouteSheetCustomer> current,
  ) async {
    final allCustomers = await ref.read(allActiveCustomersProvider.future);
    if (!context.mounted) return;
    final existingIds = current.map((e) => e.customerId).toSet();
    final available = allCustomers
        .where((c) => !existingIds.contains(c.customerId))
        .toList();

    if (available.isEmpty) {
      McToast.showInfo(context, 'All active customers are already in this route.');
      return;
    }

    int selectedId = available.first.customerId;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Customer to Route'),
          content: McDropdownField<int>(
            hintText: 'Select Customer',
            value: selectedId,
            items: available
                .map((c) => DropdownMenuItem(
                      value: c.customerId,
                      child: Text(c.name),
                    ))
                .toList(),
            onChanged: (id) {
              if (id != null) setDialogState(() => selectedId = id);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && context.mounted) {
      final nextIds = [...current.map((e) => e.customerId), selectedId];
      await ref
          .read(routeControllerProvider.notifier)
          .updateRoute(routeId, customerIds: nextIds);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sheetAsync = ref.watch(routeDeliverySheetProvider(routeId));

    return McScaffold(
      title: routeName,
      actions: [
        if (sheetAsync.hasValue)
          IconButton(
            tooltip: 'Add Customer',
            icon: const Icon(Icons.person_add_alt_1_rounded,
                color: AppColors.surface),
            onPressed: () =>
                _addCustomerDialog(context, ref, sheetAsync.value!.customers),
          ),
      ],
      bottomWidget: sheetAsync.whenOrNull(
        data: (sheet) => McFabSummaryBar(
          leadingIcon: Icons.alt_route_rounded,
          totalLabel: 'Today Sold',
          totalValue: '${sheet.totalSold}',
          balanceLabel: 'Bottle Bal.',
          balanceValue: '${sheet.totalBottleBalance}',
          onAddPressed: () => _addCustomerDialog(context, ref, sheet.customers),
        ),
      ),
      body: sheetAsync.when(
        loading: () => const McLoadingShimmer(itemCount: 5, itemHeight: 74),
        error: (err, _) => McErrorView(
          message: extractErrorMessage(err),
          onRetry: () => ref.invalidate(routeDeliverySheetProvider(routeId)),
        ),
        data: (sheet) {
          if (sheet.customers.isEmpty) {
            return McEmptyState(
              icon: Icons.groups_outlined,
              title: 'No customers in this route',
              subtitle: 'Tap + to add customers in delivery stop order.',
              actionLabel: 'Add Customer',
              onAction: () =>
                  _addCustomerDialog(context, ref, sheet.customers),
            );
          }

          return ReorderableListView.builder(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: sheet.customers.length,
            onReorderItem: (oldIndex, newIndex) async {
              final list = [...sheet.customers];
              final item = list.removeAt(oldIndex);
              list.insert(newIndex, item);
              await ref.read(routeControllerProvider.notifier).updateRoute(
                    routeId,
                    customerIds: list.map((e) => e.customerId).toList(),
                  );
            },
            itemBuilder: (context, index) {
              final c = sheet.customers[index];
              return Card(
                key: ValueKey(c.customerId),
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ListTile(
                  leading: Tooltip(
                    message: 'Tap to change position',
                    child: InkWell(
                      onTap: () => _moveToPositionDialog(
                        context,
                        ref,
                        sheet.customers,
                        index,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      child: CircleAvatar(
                        backgroundColor: AppColors.skyTint,
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  title: Text(c.name),
                  subtitle: Text(
                    'Sold: ${c.summary.todaySold} • Empty: ${c.summary.todayEmpty} • Bal: ${c.summary.bottleBalance}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline_rounded,
                            color: AppColors.danger, size: 20),
                        onPressed: () => ref
                            .read(routeControllerProvider.notifier)
                            .removeCustomer(
                              routeId: routeId,
                              customerId: c.customerId,
                            ),
                      ),
                      const Icon(Icons.drag_handle_rounded,
                          color: AppColors.mutedText),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _moveToPositionDialog(
    BuildContext context,
    WidgetRef ref,
    List<RouteSheetCustomer> customers,
    int currentIndex,
  ) async {
    final target = customers[currentIndex];
    final pos = await showDialog<int>(
      context: context,
      builder: (_) => _MoveRoutePositionDialog(
        customerName: target.name,
        currentPos: currentIndex + 1,
        totalCount: customers.length,
      ),
    );

    if (pos == null || pos - 1 == currentIndex || !context.mounted) return;
    final list = [...customers];
    final item = list.removeAt(currentIndex);
    list.insert(pos - 1, item);
    final ok = await ref.read(routeControllerProvider.notifier).updateRoute(
          routeId,
          customerIds: list.map((e) => e.customerId).toList(),
        );
    if (!context.mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Moved ${target.name} to #$pos');
    } else {
      McToast.showError(context, 'Failed to update position');
    }
  }
}

class _MoveRoutePositionDialog extends StatefulWidget {
  const _MoveRoutePositionDialog({
    required this.customerName,
    required this.currentPos,
    required this.totalCount,
  });

  final String customerName;
  final int currentPos;
  final int totalCount;

  @override
  State<_MoveRoutePositionDialog> createState() =>
      _MoveRoutePositionDialogState();
}

class _MoveRoutePositionDialogState extends State<_MoveRoutePositionDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: '${widget.currentPos}');
  String? _errorText;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Move #${widget.currentPos} ${widget.customerName}'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) {
          if (_errorText != null) setState(() => _errorText = null);
        },
        decoration: InputDecoration(
          labelText: 'New position (1 to ${widget.totalCount})',
          errorText: _errorText,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final parsed = int.tryParse(_ctrl.text.trim());
            if (parsed == null || parsed < 1 || parsed > widget.totalCount) {
              setState(() {
                _errorText = 'Enter a number between 1 and ${widget.totalCount}';
              });
              return;
            }
            Navigator.pop(context, parsed);
          },
          child: const Text('Move'),
        ),
      ],
    );
  }
}
