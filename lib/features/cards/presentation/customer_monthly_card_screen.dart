import '../data/repositories/card_repository.dart';
import 'deleted_entries.dart';
import '../../../core/services/pending_save.dart';
import 'jar_conflict_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/launcher_service.dart';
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
  // Hidden to match legacy app; flip to true if entry deletion is enabled later.
  static const bool _showDeleteEntryAction = false;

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
    required List<CustomerProductAssignment> products,
    String customerName = '',
    String customerContact = '',
    CardEntryItem? existing,
  }) async {
    final initialDate = existing != null
        ? (DateTime.tryParse(existing.date) ?? DateTime.now())
        : DateTime(_year, _month, DateTime.now().day);

    final result = await showDialog<_CardEntryDialogResult>(
      context: context,
      builder: (ctx) => _CardEntryDialog(
        customerId: widget.customerId,
        initialProductId: productId,
        initialReturnable: returnable,
        initialDate: initialDate,
        products: products,
        existing: existing,
      ),
    );

    if (result == null || !mounted) return;

    CardEntryPreview? quote;
    if (existing == null) {
      try {
        quote = await ref.read(cardRepositoryProvider).getPreview(
          customerId: widget.customerId, productId: result.productId,
          date: Formatters.isoDate(result.date),
        );
      } catch (e) {
        if (mounted) McToast.showError(context, extractErrorMessage(e));
        return;
      }
      if (!mounted) return;
    }
    final percent = existing?.gstPercent ?? quote!.gstPercent;
    final rate = existing == null ? quote!.rate : result.rate ?? existing.rate;
    if (percent > 0 && result.sold > 0) {
      final amount = (result.sold * (rate * 100).round()).round();
      final tax = (amount * (percent * 100).round() / 20000).round() / 50;
      final ok = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
        title: const Text('Confirm delivery total'),
        content: Text('GST $percent%  ${Formatters.currency(tax)}\nTotal including GST  ${Formatters.currency(amount / 100 + tax)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Save entry')),
        ],
      ));
      if (!mounted || ok != true) return;
    }
    final controller = ref.read(cardControllerProvider.notifier);
    CardEntryItem? savedItem;
    if (existing != null) {
      savedItem = await controller.updateCardEntry(
        existing.cardId,
        customerId: widget.customerId,
        purchaseCan: result.sold,
        emptyCan: result.empty,
        rate: result.rate,
        date: Formatters.isoDate(result.date),
      );
    } else {
      savedItem = await controller.createCardEntry(
        expectedRate: quote!.rate,
        expectedGst: quote.gstPercent,
        customerId: widget.customerId,
        productId: result.productId,
        purchaseCan: result.sold,
        emptyCan: result.empty,
        date: Formatters.isoDate(result.date),
      );
      if (mounted && result.productId != _selectedProductId) {
        setState(() => _selectedProductId = result.productId);
      }
    }

    if (!mounted) return;
    final st = ref.read(cardControllerProvider);
    if (st.hasError || savedItem == null) {
      if (st.error is SavePending) return;
      if (showJarConflict(context, ref, st.error)) return;
      McToast.showError(
        context,
        extractErrorMessage(st.error ?? 'Failed to update card entry'),
      );
      return;
    }

    if (result.shareOnWhatsApp) {
      final contact = savedItem.customerContact.isNotEmpty
          ? savedItem.customerContact
          : customerContact;
      if (contact.isNotEmpty) {
        final custName = savedItem.customerName.isNotEmpty
            ? savedItem.customerName
            : (customerName.isNotEmpty ? customerName : 'Customer');
        final prodName = savedItem.productName.isNotEmpty
            ? savedItem.productName
            : products
                .where((p) => p.productId == result.productId)
                .map((p) => p.productName)
                .firstOrNull ??
                'Product';
        final msg =
            'Hello $custName,\nDelivery update (${Formatters.displayDate(result.date)}):\n'
            'Product: $prodName\n'
            'Sold: ${savedItem.purchaseCan.toStringAsFixed(savedItem.purchaseCan % 1 == 0 ? 0 : 1)}\n'
            '${savedItem.returnable ? 'Empty Returned: ${savedItem.emptyCan}\nBottle Balance: ${savedItem.balanceCan}\n' : ''}'
            'Amount: ${Formatters.currency(savedItem.amount)}\n- Monthly Cards';
        await ref.read(launcherServiceProvider).openWhatsApp(
              phoneDigits: contact,
              message: msg,
            );
      }
    }

    if (!mounted) return;
    McToast.showSuccess(
      context,
      existing != null ? 'Card entry updated' : 'Card entry added',
    );
  }

  Future<void> _confirmDelete(CardEntryItem item) async {
    final Map<String, dynamic> preview;
    try {
      preview = await ref.read(cardRepositoryProvider).deletionPreview(item.cardId);
    } catch (error) {
      if (mounted && !showJarConflict(context, ref, error)) {
        McToast.showError(context, extractErrorMessage(error));
      }
      return;
    }
    if (!mounted) return;
    final remove = await showDialog<bool>(
      context: context, builder: (_) => DeleteEntryDialog(preview: preview),
    );
    if (remove == null || !mounted) return;

    final ok = await ref.read(cardControllerProvider.notifier).deleteCardEntry(
          revision: preview['revision'] as String,
          removePayment: remove,
          cardId: item.cardId,
          customerId: widget.customerId,
        );
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Entry deleted');
    } else {
      if (showJarConflict(context, ref, ref.read(cardControllerProvider).error)) return;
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
        if (widget.embedded && role == AppUserRole.vendor)
          DeletedButton(customerId: widget.customerId),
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
              if (_modeIndex != 2 ||
                  (role == AppUserRole.vendor &&
                      activeProductId > 0 &&
                      returnable)) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    if (_modeIndex != 2)
                      Expanded(
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.chevron_left_rounded),
                                onPressed: () => _modeIndex == 0
                                    ? _shiftMonth(-1)
                                    : setState(() => _year--),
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
                                onPressed: () => _modeIndex == 0
                                    ? _shiftMonth(1)
                                    : setState(() => _year++),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    if (role == AppUserRole.vendor &&
                        activeProductId > 0 &&
                        returnable) ...[
                      if (_modeIndex != 2) const SizedBox(width: AppSpacing.sm),
                      SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () => _showAdjustBalanceDialog(
                            productId: activeProductId,
                            currentBalance: totals.latestBalance,
                          ),
                          icon: const Icon(Icons.tune_rounded, size: 17),
                          label: const Text(
                            'Adjust Bal',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.skyTint,
                            foregroundColor: AppColors.primaryBlue,
                            side: const BorderSide(
                              color: AppColors.primaryBlue,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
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
                                      if (item.isManualBalance) ...[
                                        const SizedBox(height: 3),
                                        Wrap(
                                          spacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.warningBg,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                'Adjusted',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.warning,
                                                ),
                                              ),
                                            ),
                                            if (item.balanceNote != null &&
                                                item.balanceNote!.isNotEmpty)
                                              Text(
                                                item.balanceNote!,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors.slate,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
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
                                          products: products,
                                          customerName: card.customerName,
                                          customerContact: card.customerContact,
                                          existing: item,
                                        ),
                                      ),
                                      if (_showDeleteEntryAction)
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
                    products: products,
                    customerName: monthlyData?.customerName ?? '',
                    customerContact: monthlyData?.customerContact ?? '',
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
      actions: [if (role == AppUserRole.vendor) DeletedButton(customerId: widget.customerId)],
      body: content,
    );
  }

  Future<void> _showAdjustBalanceDialog({
    required int productId,
    required int currentBalance,
  }) async {
    final maxDay = DateTime(_year, _month + 1, 0).day;
    final safeDay = DateTime.now().day.clamp(1, maxDay);
    final result = await showDialog<({int actualBalance, DateTime date, String note})>(
      context: context,
      builder: (ctx) => _AdjustBalanceDialog(
        currentBalance: currentBalance,
        initialDate: DateTime(_year, _month, safeDay),
      ),
    );
    if (result == null || !mounted) return;

    final created = await ref.read(cardControllerProvider.notifier).adjustJarBalance(
          customerId: widget.customerId,
          productId: productId,
          actualBalance: result.actualBalance,
          date: Formatters.isoDate(result.date),
          note: result.note,
        );
    if (!mounted) return;
    if (created != null) {
      McToast.showSuccess(
        context,
        'Jar balance adjusted to ${created.balanceCan}',
      );
    } else {
      if (showJarConflict(context, ref, ref.read(cardControllerProvider).error)) return;
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(cardControllerProvider).error ?? 'Failed to adjust balance',
        ),
      );
    }
  }
}

class _CardEntryDialogResult {
  const _CardEntryDialogResult({
    required this.productId,
    required this.date,
    required this.sold,
    required this.empty,
    required this.shareOnWhatsApp,
    this.rate,
  });

  final int productId;
  final DateTime date;
  final num sold;
  final int empty;
  final bool shareOnWhatsApp;
  final double? rate;
}

class _CardEntryDialog extends ConsumerStatefulWidget {
  const _CardEntryDialog({
    required this.customerId,
    required this.initialProductId,
    required this.initialReturnable,
    required this.initialDate,
    required this.products,
    this.existing,
  });

  final int customerId;
  final int initialProductId;
  final bool initialReturnable;
  final DateTime initialDate;
  final List<CustomerProductAssignment> products;
  final CardEntryItem? existing;

  @override
  ConsumerState<_CardEntryDialog> createState() => _CardEntryDialogState();
}

class _CardEntryDialogState extends ConsumerState<_CardEntryDialog> {
  late final TextEditingController _soldCtrl;
  late final TextEditingController _emptyCtrl;
  late final TextEditingController _rateCtrl;
  late DateTime _pickedDate;
  late int _selectedProductId;
  bool _shareOnWhatsApp = true;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _soldCtrl = TextEditingController(
      text: existing != null ? '${existing.purchaseCan.toInt()}' : '1',
    );
    _emptyCtrl = TextEditingController(
      text: existing != null ? '${existing.emptyCan}' : '0',
    );
    _rateCtrl = TextEditingController(
      text: existing != null ? '${existing.rate}' : '',
    );
    _pickedDate = widget.initialDate;
    _selectedProductId = widget.initialProductId;
  }

  @override
  void dispose() {
    _soldCtrl.dispose();
    _emptyCtrl.dispose();
    _rateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final previewAsync = _selectedProductId > 0
        ? ref.watch(
            cardPreviewProvider(
              CardPreviewQuery(
                customerId: widget.customerId,
                productId: _selectedProductId,
                date: Formatters.isoDate(_pickedDate),
              ),
            ),
          )
        : null;
    final isReturnable =
        previewAsync?.value?.returnable ?? widget.initialReturnable;

    final hasMatchingProduct = widget.products.any(
      (p) => p.productId == _selectedProductId,
    );
    final selectedProduct = hasMatchingProduct
        ? widget.products.firstWhere((p) => p.productId == _selectedProductId)
        : (widget.products.isNotEmpty ? widget.products.first : null);

    return AlertDialog(
      title: Text(existing != null ? 'Edit Card Entry' : 'Add Card Entry'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            McDateField(
              label: 'Date',
              selectedDate: _pickedDate,
              onDateSelected: (d) => setState(() => _pickedDate = d),
            ),
            if (widget.products.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              McDropdownField<CustomerProductAssignment>(
                hintText: 'Select Product',
                prefixIcon: Icons.inventory_2_outlined,
                value: selectedProduct,
                items: widget.products
                    .map(
                      (p) => DropdownMenuItem<CustomerProductAssignment>(
                        value: p,
                        child: Text(
                          '${p.productName} (${Formatters.currency(p.rate)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: existing != null
                    ? null
                    : (p) {
                        if (p == null) return;
                        setState(() => _selectedProductId = p.productId);
                      },
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            McTextField(
              labelText: 'Sold Quantity',
              hintText: 'Sold jars',
              controller: _soldCtrl,
              keyboardType: TextInputType.number,
            ),
            if (isReturnable) ...[
              const SizedBox(height: AppSpacing.sm),
              McTextField(
                labelText: 'Empty Returned',
                hintText: 'Empty jars',
                controller: _emptyCtrl,
                keyboardType: TextInputType.number,
              ),
            ],
            if (existing != null) ...[
              const SizedBox(height: AppSpacing.sm),
              McTextField(
                labelText: 'Rate (₹)',
                hintText: 'Rate',
                controller: _rateCtrl,
                keyboardType: TextInputType.number,
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: _shareOnWhatsApp,
              onChanged: (v) => setState(() => _shareOnWhatsApp = v ?? true),
              title: const Text('Share on WhatsApp'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final sold = num.tryParse(_soldCtrl.text.trim()) ?? 0;
            final empty =
                isReturnable ? (int.tryParse(_emptyCtrl.text.trim()) ?? 0) : 0;
            final rate = double.tryParse(_rateCtrl.text.trim());
            Navigator.pop(
              context,
              _CardEntryDialogResult(
                productId: _selectedProductId,
                date: _pickedDate,
                sold: sold,
                empty: empty,
                shareOnWhatsApp: _shareOnWhatsApp,
                rate: rate,
              ),
            );
          },
          child: Text(existing != null ? 'Update' : 'Save'),
        ),
      ],
    );
  }
}


class _AdjustBalanceDialog extends StatefulWidget {
  const _AdjustBalanceDialog({
    required this.currentBalance,
    required this.initialDate,
  });

  final int currentBalance;
  final DateTime initialDate;

  @override
  State<_AdjustBalanceDialog> createState() => _AdjustBalanceDialogState();
}

class _AdjustBalanceDialogState extends State<_AdjustBalanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _balCtrl;
  late final TextEditingController _noteCtrl;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _balCtrl = TextEditingController(text: '${widget.currentBalance}');
    _noteCtrl = TextEditingController();
    _selectedDate = widget.initialDate;
  }

  @override
  void dispose() {
    _balCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final actual = int.parse(_balCtrl.text.trim());
    Navigator.of(context).pop((
      actualBalance: actual,
      date: _selectedDate,
      note: _noteCtrl.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd MMM yyyy').format(_selectedDate);
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      title: const Text(
        'Adjust Jar Balance',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.controlNavy,
        ),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm + 2),
                decoration: BoxDecoration(
                  color: AppColors.skyTint,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current balance: ${widget.currentBalance} jars',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.controlNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Creates a verified checkpoint. Edits before this date will not overwrite it.',
                      style: TextStyle(fontSize: 11.5, color: AppColors.slate),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Verification Date',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    suffixIcon: const Icon(Icons.calendar_today, size: 18),
                  ),
                  child: Text(dateStr),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _balCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Actual Jar Count',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                ),
                validator: (val) {
                  final parsed = int.tryParse((val ?? '').trim());
                  if (parsed == null || parsed < 0) {
                    return 'Enter a valid non-negative integer';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _noteCtrl,
                maxLength: 255,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Reason / Note (optional)',
                  hintText: 'e.g. Physical count verified with customer',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
          ),
          onPressed: _submit,
          child: const Text('Save Adjustment'),
        ),
      ],
    );
  }
}
