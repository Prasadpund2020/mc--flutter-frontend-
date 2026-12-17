import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/repositories/card_repository.dart';

class DeleteEntryDialog extends ConsumerStatefulWidget {
  const DeleteEntryDialog({super.key, required this.preview});
  final Map<String, dynamic> preview;
  @override
  ConsumerState<DeleteEntryDialog> createState() => _DeleteEntryDialogState();
}

class _DeleteEntryDialogState extends ConsumerState<DeleteEntryDialog> {
  bool remove = false;
  String money(AppLocalizations l10n, num amount) => amount < 0
      ? l10n
          .tr('advance_suffix', defaultValue: '{amount} advance')
          .replaceAll('{amount}', Formatters.currency(-amount))
      : amount == 0
      ? l10n.tr('settled_label', defaultValue: 'Settled')
      : l10n
          .tr('due_suffix', defaultValue: '{amount} due')
          .replaceAll('{amount}', Formatters.currency(amount));

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final p = widget.preview;
    final payment = Formatters.currency(p['paymentAmount']);
    final after = p[remove ? 'balanceWithoutPayment' : 'balanceAfter'];
    return AlertDialog(
      title: Text(l10n.tr('delete_entry_title', defaultValue: 'Delete entry?')),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("${p['customer']}  |  ${p['date']}"),
          Text(
            p['manual'] == true
                ? l10n.tr('manual_jar_count', defaultValue: 'Manual jar count')
                : "${p['product']} x ${p['quantity']}  |  ${Formatters.currency(p['amount'])}",
          ),
          if (p['canRemovePayment'] == true)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: remove,
              onChanged: (v) => setState(() => remove = v == true),
              title: Text(
                l10n
                    .tr(
                      'also_remove_payment',
                      defaultValue: 'Also remove the {amount} payment',
                    )
                    .replaceAll('{amount}', payment),
              ),
              subtitle: Text(
                l10n.tr(
                  'remove_payment_hint',
                  defaultValue:
                      'Select only if recorded by mistake. This does not refund money.',
                ),
              ),
            )
          else if (p['paymentId'] != null)
            Text(
              l10n
                  .tr(
                    'payment_stays_in_history',
                    defaultValue:
                        'The {amount} payment will stay in payment history.',
                  )
                  .replaceAll('{amount}', payment),
            )
          else if (p['legacy'] == true)
            Text(
              l10n.tr(
                'legacy_entry_unchanged',
                defaultValue:
                    'Older entry without a verified link. Orders and payments will stay unchanged.',
              ),
            ),
          const Divider(),
          if (p['stock'] != p['stockAfter'])
            Text(
              "${l10n.tr('stock_label', defaultValue: 'Stock')}: ${p['stock']} → ${p['stockAfter']}",
            ),
          if (p['jars'] != null)
            Text(
              "${l10n.tr('customer_jars_label', defaultValue: 'Customer jars')}: ${p['jars']} → ${p['jarsAfter']}",
            ),
          Text(
            "${l10n.tr('balance_label', defaultValue: 'Balance')}: ${money(l10n, p['balance'])} → ${money(l10n, after)}",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          if (p['orderId'] != null)
            Text(
              l10n
                  .tr(
                    'order_delivery_reversed',
                    defaultValue:
                        'Order #{id} stays in Past as Delivery reversed.',
                  )
                  .replaceAll('{id}', '${p['orderId']}'),
            ),
          const SizedBox(height: 12),
          Text(
            l10n.tr(
              'deleted_cannot_restore',
              defaultValue:
                  'Deleted entries stay in history and cannot be restored.',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.tr('cancel', defaultValue: 'Cancel')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(context, remove),
          child: Text(
            l10n.tr('delete_entry_btn', defaultValue: 'Delete Entry'),
          ),
        ),
      ],
    );
  }
}

class DeletedButton extends ConsumerWidget {
  const DeletedButton({
    super.key,
    required this.customerId,
    this.payments = false,
  });
  final int customerId;
  final bool payments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final fg = IconTheme.of(context).color ?? AppColors.controlNavy;
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: fg,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
      ),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusLg + 4),
          ),
        ),
        builder: (_) => FractionallySizedBox(
          heightFactor: 0.82,
          child: _History(customerId: customerId, payments: payments),
        ),
      ),
      icon: const Icon(Icons.history_rounded, size: 18),
      label: Text(
        l10n.tr('deleted_label', defaultValue: 'Deleted'),
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }
}

class _History extends ConsumerStatefulWidget {
  const _History({required this.customerId, required this.payments});
  final int customerId;
  final bool payments;
  @override
  ConsumerState<_History> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<_History> {
  final rows = <Map<String, dynamic>>[];
  int? next;
  bool loading = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await ref
          .read(cardRepositoryProvider)
          .deletedHistory(
            widget.customerId,
            widget.payments ? 'payment' : 'delivery',
            next,
          );
      if (!mounted) return;
      rows.addAll((data['items'] as List).cast<Map<String, dynamic>>());
      next = data['next'] as int?;
    } catch (e) {
      error = extractErrorMessage(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final title = widget.payments
        ? l10n.tr('deleted_payments_title', defaultValue: 'Deleted Payments')
        : l10n.tr('deleted_entries_title', defaultValue: 'Deleted Entries');
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              0,
            ),
            child: McSheetHeader(
              title: title,
              subtitle: l10n.tr(
                'all_dates_excluded',
                defaultValue: 'All dates • Excluded from totals',
              ),
              leading: CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.dangerBg,
                child: const Icon(
                  Icons.delete_sweep_outlined,
                  color: AppColors.danger,
                  size: 20,
                ),
              ),
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (rows.isEmpty && loading) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: McLoadingShimmer(itemCount: 4, itemHeight: 76),
                  );
                }
                if (rows.isEmpty && error != null) {
                  return McErrorView(
                    message: error!,
                    onRetry: load,
                  );
                }
                if (rows.isEmpty) {
                  return McEmptyState(
                    icon: Icons.history_toggle_off_rounded,
                    title: widget.payments
                        ? l10n.tr(
                            'no_deleted_payments',
                            defaultValue: 'No deleted payments',
                          )
                        : l10n.tr(
                            'no_deleted_entries',
                            defaultValue: 'No deleted entries',
                          ),
                    subtitle: l10n.tr(
                      'deleted_records_hint',
                      defaultValue:
                          'Deleted records appear here for audit tracking.',
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  itemCount: rows.length + (next != null || loading || error != null ? 1 : 0),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (_, i) {
                    if (i >= rows.length) {
                      if (error != null) {
                        return McSecondaryButton(
                          label: l10n.tr(
                            'retry_loading_more',
                            defaultValue: 'Retry loading more',
                          ),
                          icon: Icons.refresh_rounded,
                          onPressed: load,
                        );
                      }
                      return McSecondaryButton(
                        label: loading
                            ? l10n.tr('loading_dots', defaultValue: 'Loading...')
                            : l10n.tr('load_more', defaultValue: 'Load More'),
                        icon: loading ? null : Icons.expand_more_rounded,
                        onPressed: loading ? null : load,
                      );
                    }

                    final r = rows[i];
                    final e = r['original'] as Map;
                    final itemTitle = widget.payments
                        ? '${Formatters.currency(e['amount'])} • ${(e['paymentMode'] ?? 'cash').toString().toUpperCase()}'
                        : e['isManualBalance'] == 1
                            ? '${l10n.tr('jar_count_label', defaultValue: 'Jar count')}: ${e['balanceCan']}'
                            : '${e['productName']} × ${e['purchaseCan']} • ${Formatters.currency((num.tryParse('${e['purchaseCan']}') ?? 0) * (num.tryParse('${e['rate']}') ?? 0) + (num.tryParse('${e['gstAmount']}') ?? 0))}';
                    final note = (e['paymentText'] ?? '').toString().trim();
                    final reason = (r['reason'] ?? '').toString().trim();

                    return Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          dividerColor: Colors.transparent,
                        ),
                        child: ExpansionTile(
                          key: ValueKey(r['id']),
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            0,
                            AppSpacing.md,
                            AppSpacing.md,
                          ),
                          expandedCrossAxisAlignment: CrossAxisAlignment.start,
                          leading: CircleAvatar(
                            radius: 19,
                            backgroundColor: AppColors.dangerBg,
                            child: Icon(
                              widget.payments
                                  ? Icons.money_off_rounded
                                  : Icons.local_drink_outlined,
                              color: AppColors.danger,
                              size: 19,
                            ),
                          ),
                          title: Text(
                            itemTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AppColors.controlNavy,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              children: [
                                Text(
                                  '${e['date'] ?? ''}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.mutedText,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.dangerBg,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusPill,
                                    ),
                                  ),
                                  child: Text(
                                    l10n.tr(
                                      'deleted_label',
                                      defaultValue: 'Deleted',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          children: [
                            const Divider(height: 1, color: AppColors.border),
                            const SizedBox(height: AppSpacing.sm),
                            _DeletedMetaRow(
                              label: l10n.tr(
                                'deleted_by_label',
                                defaultValue: 'Deleted by',
                              ),
                              value:
                                  '${l10n.tr('vendor_label', defaultValue: 'Vendor')} #${r['deletedBy'] ?? '-'} • ${r['deletedAt'] ?? ''}',
                            ),
                            if (reason.isNotEmpty)
                              _DeletedMetaRow(
                                label: l10n.tr(
                                  'reason_label',
                                  defaultValue: 'Reason',
                                ),
                                value: reason,
                              ),
                            if (r['orderId'] != null)
                              _DeletedMetaRow(
                                label: l10n.tr(
                                  'order_label',
                                  defaultValue: 'Order',
                                ),
                                value: '#${r['orderId']}',
                              ),
                            if (r['cardId'] != null)
                              _DeletedMetaRow(
                                label: l10n.tr(
                                  'delivery_label',
                                  defaultValue: 'Delivery',
                                ),
                                value: '#${r['cardId']}',
                              ),
                            if (widget.payments && note.isNotEmpty)
                              _DeletedMetaRow(
                                label: l10n.tr(
                                  'note_label',
                                  defaultValue: 'Note',
                                ),
                                value: note,
                              ),
                            if (!widget.payments)
                              _DeletedMetaRow(
                                label: l10n.tr(
                                  'returned_label',
                                  defaultValue: 'Returned',
                                ),
                                value: '${e['emptyCan'] ?? 0}',
                              ),
                            if (r['paymentAmount'] != null &&
                                (num.tryParse('${r['paymentAmount']}') ?? 0) > 0)
                              _DeletedMetaRow(
                                label: l10n.tr(
                                  'payment_label',
                                  defaultValue: 'Payment',
                                ),
                                value:
                                    '${Formatters.currency(r['paymentAmount'])} (${r['paymentAction'] ?? ''})',
                              ),
                          ],
                        ),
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

class _DeletedMetaRow extends StatelessWidget {
  const _DeletedMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.controlNavy,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
