import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/product_models.dart';
import '../providers/product_providers.dart';

/// Stock History & Adjustment screen replacing `stock_history.html`.
class StockHistoryScreen extends ConsumerStatefulWidget {
  const StockHistoryScreen({
    super.key,
    required this.productId,
    required this.productName,
  });

  final int productId;
  final String productName;

  @override
  ConsumerState<StockHistoryScreen> createState() => _StockHistoryScreenState();
}

class _StockHistoryScreenState extends ConsumerState<StockHistoryScreen> {
  String _dateFilter = '';

  Future<void> _showStockEntryDialog({StockHistoryEntry? existing}) async {
    final initialDate = existing?.stockDate != null
        ? (DateTime.tryParse(existing!.stockDate!) ?? DateTime.now())
        : DateTime.now();

    final result = await showDialog<({int qty, DateTime date})>(
      context: context,
      builder: (ctx) => _StockEntryDialog(
        initialQty: existing != null ? '${existing.stock}' : '',
        initialDate: initialDate,
        isEdit: existing != null,
      ),
    );

    if (result == null || !mounted) return;

    final qty = result.qty;
    final isoDate = Formatters.isoDate(result.date);
    final ctrl = ref.read(productControllerProvider.notifier);

    final ok = existing == null
        ? await ctrl.addStock(
            productId: widget.productId,
            stock: qty,
            stockDate: isoDate,
          )
        : await ctrl.updateStockEntry(
            productId: widget.productId,
            stockId: existing.id,
            stock: qty,
            stockDate: isoDate,
          );

    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Stock updated');
    } else {
      final err = ref.read(productControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  Future<void> _deleteEntry(StockHistoryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Stock Entry'),
        content: Text('Delete entry of ${entry.stock} on ${entry.stockDate ?? ''}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref.read(productControllerProvider.notifier).deleteStockEntry(
          productId: widget.productId,
          stockId: entry.id,
        );
    if (!mounted) return;
    if (ok) McToast.showSuccess(context, 'Stock entry deleted');
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(productStockHistoryProvider(widget.productId));

    return McScaffold(
      title: '${widget.productName} Stock',
      actions: [
        IconButton(
          icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.surface),
          onPressed: () => _showStockEntryDialog(),
        ),
      ],
      bottomWidget: historyAsync.whenOrNull(
        data: (history) => McFabSummaryBar(
          leadingIcon: Icons.inventory_rounded,
          totalLabel: 'Current Stock',
          totalValue: '${history.currentStock}',
          balanceLabel: 'Total Added',
          balanceValue: '${history.totalAddedStock}',
          onAddPressed: () => _showStockEntryDialog(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: McTextField(
              hintText: 'Search by Date (YYYY-MM-DD)',
              prefixIcon: Icons.search_rounded,
              onChanged: (v) => setState(() => _dateFilter = v.trim()),
            ),
          ),
          Expanded(
            child: historyAsync.when(
              loading: () => const McLoadingShimmer(itemCount: 4, itemHeight: 72),
              error: (err, _) => McErrorView(
                message: extractErrorMessage(err),
                onRetry: () =>
                    ref.invalidate(productStockHistoryProvider(widget.productId)),
              ),
              data: (history) {
                final filtered = _dateFilter.isEmpty
                    ? history.entries
                    : history.entries
                        .where((e) => (e.stockDate ?? '').contains(_dateFilter))
                        .toList();

                if (filtered.isEmpty) {
                  return McEmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'No stock entries yet',
                    subtitle: 'Tap + to add stock for ${widget.productName}.',
                    actionLabel: 'Add Stock',
                    onAction: () => _showStockEntryDialog(),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    return Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.skyTint,
                          child: Text(
                            '${entry.stock > 0 ? '+' : ''}${entry.stock}',
                            style: const TextStyle(
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(entry.stockDate ?? '—'),
                        subtitle: Text('${switch (entry.kind) {
                          'verification' => 'Stock verification adjustment',
                          'opening' => 'Opening stock',
                          'legacy' => 'Historical stock change',
                          _ => 'Stock change',
                        }}: ${entry.stock}'),
                        trailing: entry.kind != 'movement' ? null : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () =>
                                  _showStockEntryDialog(existing: entry),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.danger,
                                size: 20,
                              ),
                              onPressed: () => _deleteEntry(entry),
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

class _StockEntryDialog extends StatefulWidget {
  const _StockEntryDialog({
    required this.initialQty,
    required this.initialDate,
    required this.isEdit,
  });

  final String initialQty;
  final DateTime initialDate;
  final bool isEdit;

  @override
  State<_StockEntryDialog> createState() => _StockEntryDialogState();
}

class _StockEntryDialogState extends State<_StockEntryDialog> {
  late final TextEditingController _qtyCtrl;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: widget.initialQty);
    _selectedDate = widget.initialDate;
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEdit ? 'Edit Stock Entry' : 'Add Stock'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          McDateField(
            selectedDate: _selectedDate,
            onDateSelected: (d) => setState(() => _selectedDate = d),
          ),
          const SizedBox(height: AppSpacing.md),
          McTextField(
            controller: _qtyCtrl,
            hintText: 'Stock Quantity (e.g. 50)',
            prefixIcon: Icons.inventory_2_outlined,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^-?\d*')),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final val = int.tryParse(_qtyCtrl.text.trim());
            if (val == null || val == 0) return;
            Navigator.pop(context, (qty: val, date: _selectedDate));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
