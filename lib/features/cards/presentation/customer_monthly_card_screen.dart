import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../customers/data/models/customer_models.dart';
import '../../customers/providers/customer_providers.dart';
import '../data/models/card_models.dart';
import '../providers/card_providers.dart';

/// Customer Monthly & Yearly Card Ledger replacing legacy `monthly_card.html` & `yearly_card.html`.
class CustomerMonthlyCardScreen extends ConsumerStatefulWidget {
  const CustomerMonthlyCardScreen({
    super.key,
    required this.customerId,
    this.initialProductId,
    this.embedded = false,
  });

  final int customerId;
  final int? initialProductId;
  final bool embedded;

  @override
  ConsumerState<CustomerMonthlyCardScreen> createState() =>
      _CustomerMonthlyCardScreenState();
}

class _CustomerMonthlyCardScreenState
    extends ConsumerState<CustomerMonthlyCardScreen> {
  int _modeIndex = 0; // 0: Daily, 1: Monthly Summary, 2: Yearly Summary
  int? _selectedProductId;
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
    _selectedProductId = widget.initialProductId;
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_year, _month + delta, 1);
    setState(() {
      _year = next.year;
      _month = next.month;
    });
  }

  Future<void> _showQuickEntryDialog({
    required int productId,
    required bool returnable,
    CardEntryItem? existing,
  }) async {
    final soldCtrl = TextEditingController(
      text: existing != null ? '${existing.purchaseCan.toInt()}' : '1',
    );
    final emptyCtrl = TextEditingController(
      text: existing != null ? '${existing.emptyCan}' : '0',
    );
    final rateCtrl = TextEditingController(
      text: existing != null ? '${existing.rate}' : '',
    );
    DateTime pickedDate = existing != null
        ? (DateTime.tryParse(existing.date) ?? DateTime.now())
        : DateTime(_year, _month, DateTime.now().day);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing != null ? 'Edit Card Entry' : 'Add Card Entry'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                McDateField(
                  label: 'Date',
                  selectedDate: pickedDate,
                  onDateSelected: (d) => setDialogState(() => pickedDate = d),
                ),
                const SizedBox(height: AppSpacing.sm),
                McTextField(
                  labelText: 'Sold Quantity',
                  hintText: 'Sold jars',
                  controller: soldCtrl,
                  keyboardType: TextInputType.number,
                ),
                if (returnable) ...[
                  const SizedBox(height: AppSpacing.sm),
                  McTextField(
                    labelText: 'Empty Returned',
                    hintText: 'Empty jars',
                    controller: emptyCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ],
                if (existing != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  McTextField(
                    labelText: 'Rate (₹)',
                    hintText: 'Rate',
                    controller: rateCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(existing != null ? 'Update' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !mounted) {
      soldCtrl.dispose();
      emptyCtrl.dispose();
      rateCtrl.dispose();
      return;
    }

    final sold = num.tryParse(soldCtrl.text.trim()) ?? 0;
    final empty = returnable ? (int.tryParse(emptyCtrl.text.trim()) ?? 0) : 0;
    final rate = double.tryParse(rateCtrl.text.trim());
    soldCtrl.dispose();
    emptyCtrl.dispose();
    rateCtrl.dispose();

    final controller = ref.read(cardControllerProvider.notifier);
    if (existing != null) {
      await controller.updateCardEntry(
        existing.cardId,
        customerId: widget.customerId,
        purchaseCan: sold,
        emptyCan: empty,
        rate: rate,
        date: Formatters.isoDate(pickedDate),
      );
    } else {
      await controller.createCardEntry(
        customerId: widget.customerId,
        productId: productId,
        purchaseCan: sold,
        emptyCan: empty,
        date: Formatters.isoDate(pickedDate),
      );
    }

    if (!mounted) return;
    final st = ref.read(cardControllerProvider);
    if (st.hasError) {
      McToast.showError(
        context,
        extractErrorMessage(st.error ?? 'Failed to update card entry'),
      );
    } else {
      McToast.showSuccess(
        context,
        existing != null ? 'Card entry updated' : 'Card entry added',
      );
    }
  }

  Future<void> _confirmDelete(CardEntryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Entry'),
        content: Text('Delete entry on ${item.date}?'),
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

    final ok = await ref.read(cardControllerProvider.notifier).deleteCardEntry(
          cardId: item.cardId,
          customerId: widget.customerId,
        );
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Entry deleted');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(cardControllerProvider).error ?? 'Failed to delete entry',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).role;
    final canCreate =
        role == AppUserRole.vendor || role == AppUserRole.driver;

    final productsAsync =
        ref.watch(customerProductsProvider(widget.customerId));
    final products =
        productsAsync.value ?? const <CustomerProductAssignment>[];

    if (_selectedProductId == null && products.isNotEmpty) {
      final preferred = products.firstWhere(
        (p) => p.defaultProduct,
        orElse: () => products.first,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedProductId == null) {
          setState(() => _selectedProductId = preferred.productId);
        }
      });
    }

    final selectedProductId = _selectedProductId;
    final monthlyAsync = (_modeIndex == 0 && selectedProductId != null)
        ? ref.watch(
            customerMonthlyCardProvider(
              MonthlyCardQuery(
                customerId: widget.customerId,
                productId: selectedProductId,
                year: _year,
                month: _month,
              ),
            ),
          )
        : null;

    final summaryPeriod = _modeIndex == 2 ? 'yearly' : 'monthly';
    final periodSummaryAsync = (_modeIndex != 0 && selectedProductId != null)
        ? ref.watch(
            customerCardSummaryProvider(
              CardSummaryQuery(
                customerId: widget.customerId,
                productId: selectedProductId,
                period: summaryPeriod,
                year: _modeIndex == 1 ? _year : null,
              ),
            ),
          )
        : null;

    final monthlyData = monthlyAsync?.value;
    final totals = _modeIndex == 0
        ? (monthlyData?.totals ?? const MonthlyCardTotals())
        : (periodSummaryAsync?.value?.totals ?? const MonthlyCardTotals());
    final activeProductId =
        selectedProductId ?? monthlyData?.product.id ?? 0;
    final returnable = monthlyData?.product.returnable ?? true;

    final monthLabel =
        DateFormat('MMMM yyyy').format(DateTime(_year, _month, 1));

    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Column(
            children: [
              McSegmentedTabs(
                tabs: const ['Daily', 'Monthly', 'Yearly'],
                selectedIndex: _modeIndex,
                onChanged: (idx) => setState(() => _modeIndex = idx),
              ),
              if (products.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: products.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (context, idx) {
                      final prod = products[idx];
                      final selected = prod.productId ==
                          (_selectedProductId ?? monthlyData?.product.id);
                      return ChoiceChip(
                        label: Text(prod.productName),
                        selected: selected,
                        onSelected: (_) => setState(
                          () => _selectedProductId = prod.productId,
                        ),
                      );
                    },
                  ),
                ),
              ],
              if (_modeIndex != 2) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        onPressed: () =>
                            _modeIndex == 0 ? _shiftMonth(-1) : setState(() => _year--),
                      ),
                      Text(
                        _modeIndex == 0 ? monthLabel : '$_year',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.controlNavy,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        onPressed: () =>
                            _modeIndex == 0 ? _shiftMonth(1) : setState(() => _year++),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: selectedProductId == null
              ? productsAsync.when(
                  loading: () =>
                      const McLoadingShimmer(itemCount: 5, itemHeight: 72),
                  error: (err, _) => McErrorView(
                    message: extractErrorMessage(err),
                    onRetry: () => ref.invalidate(
                      customerProductsProvider(widget.customerId),
                    ),
                  ),
                  data: (_) => const McEmptyState(
                    title: 'No Products Assigned',
                    subtitle:
                        'Ask your vendor to assign a product to view your card.',
                    icon: Icons.water_drop_outlined,
                  ),
                )
              : (_modeIndex == 0
                  ? monthlyAsync!.when(
                  loading: () =>
                      const McLoadingShimmer(itemCount: 5, itemHeight: 72),
                  error: (err, _) => McErrorView(
                    message: extractErrorMessage(err),
                    onRetry: () => ref.invalidate(customerMonthlyCardProvider),
                  ),
                  data: (card) {
                    if (card.items.isEmpty) {
                      return const McEmptyState(
                        title: 'No deliveries recorded',
                        subtitle:
                            'No jar card entries found for this month.',
                        icon: Icons.event_busy_outlined,
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      itemCount: card.items.length,
                      itemBuilder: (context, idx) {
                        final item = card.items[idx];
                        return Card(
                          margin:
                              const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppColors.skyTint,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusMd,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    item.date.length >= 10
                                        ? item.date.substring(8, 10)
                                        : item.date,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Sold: ${item.purchaseCan.toInt()}'
                                        '${card.product.returnable ? ' • Empty: ${item.emptyCan} • Bal: ${item.balanceCan}' : ''}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.controlNavy,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${Formatters.currency(item.amount)}'
                                        '${item.deliveredBy != null && item.deliveredBy!.isNotEmpty ? ' • By ${item.deliveredBy}' : ''}'
                                        '${item.time.isNotEmpty ? ' • ${item.time}' : ''}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.slate,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (item.canEdit && role == AppUserRole.vendor)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Edit',
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 19,
                                          color: AppColors.primaryBlue,
                                        ),
                                        onPressed: () =>
                                            _showQuickEntryDialog(
                                          productId: item.productId,
                                          returnable: card.product.returnable,
                                          existing: item,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete',
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 19,
                                          color: AppColors.danger,
                                        ),
                                        onPressed: () => _confirmDelete(item),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                )
              : periodSummaryAsync!.when(
                  loading: () =>
                      const McLoadingShimmer(itemCount: 4, itemHeight: 72),
                  error: (err, _) => McErrorView(
                    message: extractErrorMessage(err),
                    onRetry: () => ref.invalidate(customerCardSummaryProvider),
                  ),
                  data: (summaryRes) {
                    if (summaryRes.periods.isEmpty) {
                      return const McEmptyState(
                        title: 'No summary records',
                        subtitle: 'No entries recorded for this period yet.',
                        icon: Icons.bar_chart_rounded,
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      itemCount: summaryRes.periods.length,
                      itemBuilder: (context, idx) {
                        final row = summaryRes.periods[idx];
                        return Card(
                          margin:
                              const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.skyTint,
                              child: const Icon(
                                Icons.calendar_month_outlined,
                                color: AppColors.primaryBlue,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              row.label,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              'Sold: ${row.sold.toInt()} • Empty: ${row.empty} • Bal: ${row.balance}',
                            ),
                            trailing: Text(
                              Formatters.currency(row.amount),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.controlNavy,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                )),
        ),
        McFabSummaryBar(
          totalLabel: 'Sold / Amt',
          totalValue:
              '${totals.sold.toInt()} • ${Formatters.currency(totals.amount)}',
          balanceLabel: 'Latest Bal',
          balanceValue: '${totals.latestBalance}',
          onAddPressed: (canCreate && activeProductId > 0)
              ? () => _showQuickEntryDialog(
                    productId: activeProductId,
                    returnable: returnable,
                  )
              : null,
        ),
      ],
    );

    if (widget.embedded) {
      return content;
    }

    return McScaffold(
      title: monthlyData?.customerName.isNotEmpty == true
          ? '${monthlyData!.customerName} Card'
          : 'Monthly Card',
      body: content,
    );
  }
}
