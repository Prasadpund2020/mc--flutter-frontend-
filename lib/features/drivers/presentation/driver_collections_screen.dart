import '../../../core/services/data_changes.dart';
import 'direct_receipts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/driver_models.dart';
import '../data/repositories/driver_repository.dart';
import '../providers/driver_providers.dart';

final _allDriverCollectionsProvider = FutureProvider.autoDispose<
    ({List<DriverCollectionBucket> drivers, num grandTotal})>((ref) {
  watchChanges(ref, const [Change.payment, Change.delivery, Change.customer, Change.driver]);
  return ref.watch(driverRepositoryProvider).getAllCollections();
});

/// Driver Cash Collection & Settlement screen replacing legacy `collection.html`.
class DriverCollectionsScreen extends ConsumerStatefulWidget {
  const DriverCollectionsScreen({super.key, this.initialDriverId});

  final int? initialDriverId;

  @override
  ConsumerState<DriverCollectionsScreen> createState() =>
      _DriverCollectionsScreenState();
}

class _DriverCollectionsScreenState
    extends ConsumerState<DriverCollectionsScreen> {
  late int? _selectedDriverId = widget.initialDriverId;
  final Set<int> _selectedPaymentIds = <int>{};
  bool _submitting = false;

  void _refreshCollections() {
    ref.invalidate(directReceiptsProvider);
    ref.invalidate(driversListProvider);
    ref.invalidate(_allDriverCollectionsProvider);
    if (_selectedDriverId != null) {
      ref.invalidate(driverCollectionsProvider(_selectedDriverId!));
    }
  }

  Future<void> _confirmAndMarkCollected(
    List<({int driverId, String driverName, DriverCollectionPayment payment})>
        selectedRows,
    num selectedAmount,
  ) async {
    if (selectedRows.isEmpty || _submitting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Receive Payment'),
        content: Text(
          'Did you receive ${Formatters.currency(selectedAmount)} '
          '(${selectedRows.length} payment${selectedRows.length == 1 ? '' : 's'})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      final paymentIds = selectedRows.map((e) => e.payment.paymentId).toList();
      final driverIds = selectedRows.map((e) => e.driverId).toSet();
      final ok = await ref.read(driverControllerProvider.notifier).markCollected(
            driverId: _selectedDriverId ?? driverIds.first,
            paymentIds: paymentIds,
          );
      if (!mounted) return;
      if (ok) {
        setState(() => _selectedPaymentIds.clear());
        for (final dId in driverIds) {
          ref.invalidate(driverCollectionsProvider(dId));
        }
        _refreshCollections();
        McToast.showSuccess(
          context,
          'Marked ${Formatters.currency(selectedAmount)} as received',
        );
      } else {
        final err = ref.read(driverControllerProvider).error;
        McToast.showError(
          context,
          extractErrorMessage(err ?? 'Failed to mark payments collected'),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final driversAsync = ref.watch(driversListProvider);
    final collectionsAsync = _selectedDriverId == null
        ? ref.watch(_allDriverCollectionsProvider)
        : ref.watch(driverCollectionsProvider(_selectedDriverId!));

    final drivers = driversAsync.value ?? const <DriverItem>[];
    final selectedDriverItem = _selectedDriverId == null
        ? null
        : drivers.where((d) => d.id == _selectedDriverId).firstOrNull;

    final data = collectionsAsync.value;
    final flatRows =
        <({int driverId, String driverName, DriverCollectionPayment payment})>[];
    if (data != null) {
      for (final bucket in data.drivers) {
        for (final p in bucket.payments) {
          flatRows.add((
            driverId: bucket.driverId,
            driverName: bucket.driverName,
            payment: p,
          ));
        }
      }
    }

    final validIds = flatRows.map((e) => e.payment.paymentId).toSet();
    final activeSelectedIds = _selectedPaymentIds.intersection(validIds);
    final selectedRows = flatRows
        .where((e) => activeSelectedIds.contains(e.payment.paymentId))
        .toList();
    final selectedAmount = selectedRows.fold<num>(
      0,
      (sum, row) => sum + row.payment.amount,
    );
    final totalAmount = data?.grandTotal ?? 0;
    final allSelected =
        flatRows.isNotEmpty && activeSelectedIds.length == flatRows.length;

    return McScaffold(
      title: 'Driver Collections',
      enableDrawer: true,
      actions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh_rounded),
          onPressed: _refreshCollections,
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
            child: McDropdownField<DriverItem?>(
              hintText: 'All Drivers',
              prefixIcon: Icons.local_shipping_outlined,
              value: selectedDriverItem,
              items: [
                const DropdownMenuItem<DriverItem?>(
                  value: null,
                  child: Text('All Drivers'),
                ),
                ...drivers.map(
                  (d) => DropdownMenuItem<DriverItem?>(
                    value: d,
                    child: Text(
                      d.uncollectedAmount > 0
                          ? '${d.name} (${Formatters.currency(d.uncollectedAmount)})'
                          : d.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (d) {
                setState(() {
                  _selectedDriverId = d?.id;
                  _selectedPaymentIds.clear();
                });
              },
            ),
          ),
          DirectReceiptsButton(driverId: _selectedDriverId, canReview: true),
          if (flatRows.isNotEmpty)
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Customer',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate,
                          ),
                    ),
                  ),
                  Text(
                    'Amount',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate,
                        ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Checkbox(
                    value: allSelected,
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _selectedPaymentIds
                            ..clear()
                            ..addAll(validIds);
                        } else {
                          _selectedPaymentIds.clear();
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
          Expanded(
            child: collectionsAsync.when(
              loading: () => const McLoadingShimmer(),
              error: (err, _) => McErrorView(
                message: extractErrorMessage(err),
                onRetry: _refreshCollections,
              ),
              data: (_) {
                if (flatRows.isEmpty) {
                  return McEmptyState(
                    icon: Icons.payments_outlined,
                    title: 'No Pending Driver Collections',
                    subtitle: _selectedDriverId == null
                        ? 'No payments awaiting driver handover.'
                        : 'This driver has no uncollected payments.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => _refreshCollections(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    itemCount: flatRows.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final row = flatRows[index];
                      final p = row.payment;
                      final checked = activeSelectedIds.contains(p.paymentId);
                      final subtitleParts = <String>[
                        if (_selectedDriverId == null &&
                            row.driverName.isNotEmpty)
                          'Driver: ${row.driverName}',
                        if ((p.date ?? '').isNotEmpty)
                          '${p.date}${(p.time ?? '').isNotEmpty ? ' • ${p.time}' : ''}',
                        if (p.paymentMode.isNotEmpty) p.paymentMode,
                      ];

                      return Card(
                        margin: EdgeInsets.zero,
                        child: CheckboxListTile(
                          value: checked,
                          onChanged: (v) {
                            setState(() {
                              if (v == true) {
                                _selectedPaymentIds.add(p.paymentId);
                              } else {
                                _selectedPaymentIds.remove(p.paymentId);
                              }
                            });
                          },
                          title: Text(
                            p.customerName.isNotEmpty
                                ? p.customerName
                                : 'Customer #${p.customerId}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: subtitleParts.isNotEmpty
                              ? Text(
                                  subtitleParts.join(' • '),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.slate,
                                  ),
                                )
                              : null,
                          secondary: Text(
                            Formatters.currency(p.amount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.controlNavy,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.border),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Selected: ${Formatters.currency(selectedAmount)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        Text(
                          'Pending handover: ${Formatters.currency(totalAmount)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.slate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: (selectedRows.isEmpty || _submitting)
                        ? null
                        : () => _confirmAndMarkCollected(
                              selectedRows,
                              selectedAmount,
                            ),
                    icon: _submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('Confirm handover'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
