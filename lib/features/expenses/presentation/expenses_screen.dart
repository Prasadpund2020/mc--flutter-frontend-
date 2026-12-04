import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/expense_models.dart';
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

  @override
  Widget build(BuildContext context) {
    final filter = ExpenseFilter(
      search: _searchController.text.trim(),
      type: _selectedType,
    );
    final expensesAsync = ref.watch(expensesListProvider(filter));
    final suggestions =
        ref.watch(expenseSuggestionsProvider).value ?? const ExpenseSuggestions();
    final res = expensesAsync.value;

    return McScaffold(
      title: 'Expenses',
      enableDrawer: true,
      actions: [
        IconButton(
          tooltip: 'Add Expense',
          icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.surface),
          onPressed: () => _openExpenseForm(),
        ),
      ],
      bottomWidget: McFabSummaryBar(
        totalLabel: 'Total Expense',
        totalValue: Formatters.currency(res?.totalAmount ?? 0),
        balanceLabel: 'Records',
        balanceValue: '${res?.items.length ?? 0}',
        leadingIcon: Icons.receipt_outlined,
        onAddPressed: () => _openExpenseForm(),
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
                  hintText: 'Search by type, employee or amount...',
                  prefixIcon: Icons.search_rounded,
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                ),
                if (suggestions.types.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: ChoiceChip(
                            label: const Text('All'),
                            selected: _selectedType == null,
                            onSelected: (_) => setState(() => _selectedType = null),
                          ),
                        ),
                        ...suggestions.types.map(
                          (t) => Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.xs),
                            child: ChoiceChip(
                              label: Text(t),
                              selected: _selectedType == t,
                              onSelected: (_) => setState(() => _selectedType = t),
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
              onRefresh: () async => ref.invalidate(expensesListProvider),
              child: expensesAsync.when(
                loading: () =>
                    const McLoadingShimmer(itemCount: 4, itemHeight: 76),
                error: (err, _) => McErrorView(
                  message: extractErrorMessage(err),
                  onRetry: () => ref.invalidate(expensesListProvider),
                ),
                data: (listRes) {
                  if (listRes.items.isEmpty) {
                    return McEmptyState(
                      title: 'No expenses recorded',
                      subtitle: 'Tap + to add fuel, salary, or shop expenses.',
                      icon: Icons.receipt_long_outlined,
                      actionLabel: 'Add Expense',
                      onAction: () => _openExpenseForm(),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    itemCount: listRes.items.length,
                    itemBuilder: (context, idx) {
                      final item = listRes.items[idx];
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.skyTint,
                            child: Icon(
                              Icons.receipt_outlined,
                              color: AppColors.primaryBlue,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            item.type,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${item.expenseDate}'
                            '${item.employeeName.isNotEmpty ? ' • ${item.employeeName}' : ''}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                Formatters.currency(item.amount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.controlNavy,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 19,
                                  color: AppColors.primaryBlue,
                                ),
                                onPressed: () =>
                                    _openExpenseForm(existing: item),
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
                        ),
                      );
                    },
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
        AppSpacing.xl,
        AppSpacing.xl,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing != null ? 'Edit Expense' : 'Add New Expense',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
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
