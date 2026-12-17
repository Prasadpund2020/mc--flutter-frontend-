import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/expense_models.dart';
import '../data/repositories/expense_repository.dart';
import '../providers/expense_providers.dart';

/// Vendor Expenses screen replacing `expenses.html`.
class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  final _searchController = TextEditingController();
  String? _selectedType;
  final List<ExpenseItem> _extraExpenses = [];
  int _loadedPage = 1;
  bool _loadingMore = false;
  ExpenseFilter? _lastFilter;

  int _pageGeneration = 0;

  void _resetPagination() {
    _pageGeneration++;
    _extraExpenses.clear();
    _loadedPage = 1;
    _loadingMore = false;
  }

  Future<void> _loadMore(ExpenseFilter filter) async {
    if (_loadingMore) return;
    final generation = _pageGeneration;
    setState(() => _loadingMore = true);
    try {
      final nextPage = _loadedPage + 1;
      final res = await ref.read(expenseRepositoryProvider).listExpenses(
            type: filter.type,
            search: filter.search,
            page: nextPage,
            limit: 50,
          );
      if (!mounted || generation != _pageGeneration) return;
      final existingIds = _extraExpenses.map((e) => e.id).toSet();
      setState(() {
        _extraExpenses.addAll(
          res.items.where((e) => !existingIds.contains(e.id)),
        );
        _loadedPage = nextPage;
      });
    } catch (err) {
      if (mounted && generation == _pageGeneration) {
        McToast.showError(context, extractErrorMessage(err));
      }
    } finally {
      if (mounted && generation == _pageGeneration) {
        setState(() => _loadingMore = false);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openExpenseForm({ExpenseItem? existing}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ExpenseFormSheet(existing: existing),
    );
  }

  Future<void> _confirmDelete(ExpenseItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text(
          'Delete "${item.type}" (${Formatters.currency(item.amount)})?',
        ),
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

    final ok =
        await ref.read(expenseControllerProvider.notifier).deleteExpense(item.id);
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Expense deleted');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(expenseControllerProvider).error ?? 'Delete failed',
        ),
      );
    }
  }

  static const Color _amberAccent = Color(0xFFD99B16);
  static const Color _amberSoftBg = Color(0xFFFEF7E6);

  IconData _iconForType(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('fuel') ||
        lower.contains('diesel') ||
        lower.contains('petrol') ||
        lower.contains('vehicle') ||
        lower.contains('transport')) {
      return Icons.local_shipping_outlined;
    }
    if (lower.contains('jar') ||
        lower.contains('bottle') ||
        lower.contains('water') ||
        lower.contains('can')) {
      return Icons.water_drop_outlined;
    }
    if (lower.contains('salary') ||
        lower.contains('labour') ||
        lower.contains('staff') ||
        lower.contains('driver')) {
      return Icons.person_outline_rounded;
    }
    return Icons.receipt_long_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final filter = ExpenseFilter(
      search: _searchController.text.trim(),
      type: _selectedType,
    );
    if (_lastFilter != filter) {
      _lastFilter = filter;
      _resetPagination();
    }
    // Later pages belong to this specific first-page result.
    ref.listen(expensesListProvider(filter), (previous, next) {
      if (next.isLoading) _resetPagination();
    });
    final expensesAsync = ref.watch(expensesListProvider(filter));
    final suggestions =
        ref.watch(expenseSuggestionsProvider).value ?? const ExpenseSuggestions();

    return McScaffold(
      title: 'Expenses',
      enableDrawer: true,
      actions: [
        IconButton(
          tooltip: 'Add Expense',
          icon: const Icon(
            Icons.add_circle_outline_rounded,
            color: AppColors.surface,
          ),
          onPressed: () => _openExpenseForm(),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openExpenseForm(),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: AppColors.surface,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Expense',
          style: TextStyle(fontWeight: FontWeight.w700),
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
            child: Column(
              children: [
                McTextField(
                  hintText: 'Search by type, employee or amount',
                  prefixIcon: Icons.search_rounded,
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                ),
                if (suggestions.types.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: ChoiceChip(
                            label: const Text('All'),
                            selected: _selectedType == null,
                            onSelected: (_) =>
                                setState(() => _selectedType = null),
                          ),
                        ),
                        ...suggestions.types.map(
                          (t) => Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.xs),
                            child: ChoiceChip(
                              label: Text(t),
                              selected: _selectedType == t,
                              onSelected: (_) =>
                                  setState(() => _selectedType = t),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                setState(_resetPagination);
                ref.invalidate(expensesListProvider);
              },
              child: expensesAsync.when(
                loading: () =>
                    const McLoadingShimmer(itemCount: 4, itemHeight: 76),
                error: (err, _) => McErrorView(
                  message: extractErrorMessage(err),
                  onRetry: () {
                    setState(_resetPagination);
                    ref.invalidate(expensesListProvider);
                  },
                ),
                data: (listRes) {
                  final page1Ids = listRes.items.map((e) => e.id).toSet();
                  final allItems = [
                    ...listRes.items,
                    ..._extraExpenses.where((e) => !page1Ids.contains(e.id)),
                  ];
                  final hasMore = allItems.length < listRes.total;
                  if (allItems.isEmpty) {
                    return McEmptyState(
                      title: 'No expenses recorded',
                      subtitle: 'Tap + to add fuel, salary, or shop expenses.',
                      icon: Icons.receipt_long_outlined,
                      actionLabel: 'Add Expense',
                      onAction: () => _openExpenseForm(),
                    );
                  }

                  final now = DateTime.now();
                  final monthPrefix =
                      '${now.year}-${now.month.toString().padLeft(2, '0')}';
                  double thisMonthTotal = 0;
                  final byHead = <String, double>{};
                  for (final e in listRes.items) {
                    if (e.expenseDate.startsWith(monthPrefix)) {
                      thisMonthTotal += e.amount;
                    }
                    final head =
                        e.type.trim().isEmpty ? 'Other' : e.type.trim();
                    byHead[head] = (byHead[head] ?? 0) + e.amount;
                  }
                  final avgPerDay =
                      now.day > 0 ? thisMonthTotal / now.day : 0.0;
                  final topHeads = byHead.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value));
                  final top5 = topHeads.take(5).toList();
                  final maxHead = top5.isNotEmpty && top5.first.value > 0
                      ? top5.first.value
                      : 1.0;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      96,
                    ),
                    children: [
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              children: [
                                _ExpenseKpiCell(
                                  value: Formatters.currency(listRes.totalAmount),
                                  label: 'Total Expense',
                                  valueColor: AppColors.danger,
                                ),
                                const VerticalDivider(
                                  width: 1,
                                  color: AppColors.border,
                                ),
                                _ExpenseKpiCell(
                                  value: Formatters.currency(thisMonthTotal),
                                  label: 'This month',
                                  valueColor: AppColors.controlNavy,
                                ),
                                const VerticalDivider(
                                  width: 1,
                                  color: AppColors.border,
                                ),
                                _ExpenseKpiCell(
                                  value: '${listRes.items.length}',
                                  label: 'Records',
                                  valueColor: AppColors.controlNavy,
                                ),
                                const VerticalDivider(
                                  width: 1,
                                  color: AppColors.border,
                                ),
                                _ExpenseKpiCell(
                                  value: Formatters.currency(avgPerDay),
                                  label: 'Avg / day',
                                  valueColor: AppColors.controlNavy,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (top5.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Top expense heads',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.controlNavy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Where the money goes',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.mutedText,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                for (var i = 0; i < top5.length; i++) ...[
                                  if (i > 0)
                                    const SizedBox(height: AppSpacing.sm + 2),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          top5[i].key,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.controlNavy,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Text(
                                        Formatters.currency(top5[i].value),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.controlNavy,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusPill,
                                    ),
                                    child: LinearProgressIndicator(
                                      value: (top5[i].value / maxHead)
                                          .clamp(0.0, 1.0),
                                      minHeight: 6,
                                      backgroundColor: AppColors.background,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        _amberAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (var i = 0; i < allItems.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  color: AppColors.border,
                                ),
                              _ExpenseListRow(
                                item: allItems[i],
                                icon: _iconForType(allItems[i].type),
                                iconBg: _amberSoftBg,
                                iconColor: _amberAccent,
                                onTap: () => _openExpenseForm(
                                  existing: allItems[i],
                                ),
                                onDelete: () => _confirmDelete(allItems[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (hasMore) ...[
                        const SizedBox(height: AppSpacing.sm),
                        McLoadMoreFooter(
                          loadedCount: allItems.length,
                          totalCount: listRes.total,
                          isLoading: _loadingMore,
                          onLoadMore: () => _loadMore(filter),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseKpiCell extends StatelessWidget {
  const _ExpenseKpiCell({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpenseListRow extends StatelessWidget {
  const _ExpenseListRow({
    required this.item,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
    required this.onDelete,
  });

  final ExpenseItem item;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (item.employeeName.trim().isNotEmpty) item.employeeName.trim(),
      if (item.expenseDate.trim().isNotEmpty) item.expenseDate.trim(),
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 4,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.type,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.controlNavy,
                    ),
                  ),
                  if (subtitleParts.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '- ${Formatters.currency(item.amount)}',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.danger,
              ),
            ),
            IconButton(
              tooltip: 'Delete',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: AppColors.mutedText,
              ),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpenseFormSheet extends ConsumerStatefulWidget {
  const _ExpenseFormSheet({this.existing});

  final ExpenseItem? existing;

  @override
  ConsumerState<_ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends ConsumerState<_ExpenseFormSheet> {
  final _typeController = TextEditingController();
  final _employeeController = TextEditingController();
  final _amountController = TextEditingController();
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _typeController.text = e.type;
      _employeeController.text = e.employeeName;
      _amountController.text =
          e.amount % 1 == 0 ? '${e.amount.toInt()}' : e.amount.toStringAsFixed(2);
      _selectedDate = DateTime.tryParse(e.expenseDate) ?? DateTime.now();
    } else {
      _selectedDate = DateTime.now();
    }
  }

  @override
  void dispose() {
    _typeController.dispose();
    _employeeController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final type = _typeController.text.trim();
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (type.isEmpty) {
      McToast.showError(context, 'Enter expense type');
      return;
    }
    if (amount <= 0) {
      McToast.showError(context, 'Enter valid amount');
      return;
    }

    final controller = ref.read(expenseControllerProvider.notifier);
    ExpenseItem? saved;
    if (widget.existing != null) {
      saved = await controller.updateExpense(
        widget.existing!.id,
        type: type,
        employeeName: _employeeController.text.trim(),
        amount: amount,
        expenseDate: Formatters.isoDate(_selectedDate),
      );
    } else {
      saved = await controller.createExpense(
        type: type,
        employeeName: _employeeController.text.trim(),
        amount: amount,
        expenseDate: Formatters.isoDate(_selectedDate),
      );
    }

    if (!mounted) return;
    if (saved == null) {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(expenseControllerProvider).error ?? 'Failed to save expense',
        ),
      );
      return;
    }
    McToast.showSuccess(
      context,
      widget.existing != null ? 'Expense updated' : 'Expense added',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final suggestions =
        ref.watch(expenseSuggestionsProvider).value ?? const ExpenseSuggestions();
    final isSaving = ref.watch(expenseControllerProvider).isLoading;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            McSheetHeader(
              title: widget.existing != null ? 'Edit Expense' : 'Add New Expense',
              subtitle: 'Track fuel, salary or shop spending',
              icon: Icons.receipt_long_outlined,
            ),
            McDateField(
              label: 'Expense Date',
              selectedDate: _selectedDate,
              onDateSelected: (d) => setState(() => _selectedDate = d),
            ),
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Expense Type',
              hintText: 'e.g., Fuel, Salary, Maintenance',
              prefixIcon: Icons.category_outlined,
              controller: _typeController,
            ),
            if (suggestions.types.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                children: suggestions.types
                    .take(6)
                    .map(
                      (t) => ActionChip(
                        label: Text(t),
                        onPressed: () => setState(() => _typeController.text = t),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Amount (₹)',
              hintText: 'Enter amount',
              prefixIcon: Icons.currency_rupee_rounded,
              controller: _amountController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Employee Name (optional)',
              hintText: 'Enter employee name',
              prefixIcon: Icons.person_outline_rounded,
              controller: _employeeController,
            ),
            if (suggestions.employeeNames.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                children: suggestions.employeeNames
                    .take(6)
                    .map(
                      (e) => ActionChip(
                        label: Text(e),
                        onPressed: () =>
                            setState(() => _employeeController.text = e),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            McPrimaryButton(
              label: widget.existing != null ? 'Update Expense' : 'Save Expense',
              isLoading: isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
