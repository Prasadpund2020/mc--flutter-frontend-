import '../../cards/presentation/deleted_entries.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/payment_models.dart';
import '../data/repositories/payment_repository.dart';
import '../providers/payment_providers.dart';
import 'payments_screen.dart';

/// Customer Payment History & Monthly Ledger replacing `history.html` & `update_payment.html`.
class CustomerPaymentHistoryScreen extends ConsumerStatefulWidget {
  const CustomerPaymentHistoryScreen({
    super.key,
    required this.customerId,
    this.embedded = false,
  });

  final int customerId;
  final bool embedded;

  @override
  ConsumerState<CustomerPaymentHistoryScreen> createState() =>
      _CustomerPaymentHistoryScreenState();
}

class _CustomerPaymentHistoryScreenState
    extends ConsumerState<CustomerPaymentHistoryScreen> {
  late int _year;
  late int _month;
  final List<PaymentEntryItem> _extraItems = [];
  CustomerPaymentHistoryResponse? _firstPage;
  int _loadedPage = 1;
  bool _loadingMore = false;
  CustomerPaymentQuery? _lastQuery;

  void _resetPagination() {
    _extraItems.clear();
    _loadedPage = 1;
    _loadingMore = false;
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    final page = _firstPage;
    setState(() => _loadingMore = true);
    try {
      final nextPage = _loadedPage + 1;
      final res = await ref.read(paymentRepositoryProvider).getCustomerHistory(
            widget.customerId,
            year: _year,
            month: _month,
            page: nextPage,
            limit: 50,
          );
      if (!mounted || !identical(page, _firstPage)) return;
      final existingIds = _extraItems.map((e) => e.paymentId).toSet();
      setState(() {
        _extraItems.addAll(
          res.items.where((e) => !existingIds.contains(e.paymentId)),
        );
        _loadedPage = nextPage;
      });
    } catch (err) {
      if (mounted && identical(page, _firstPage)) {
        McToast.showError(context, extractErrorMessage(err));
      }
    } finally {
      if (mounted && identical(page, _firstPage)) {
        setState(() => _loadingMore = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_year, _month + delta, 1);
    setState(() {
      _year = next.year;
      _month = next.month;
    });
  }

  Future<void> _confirmDelete(PaymentEntryItem entry) async {
    final l10n = ref.read(l10nProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          l10n.tr('delete_payment_title', defaultValue: 'Delete Payment'),
        ),
        content: Text(
          l10n
              .tr(
                'delete_payment_confirm',
                defaultValue:
                    'Delete payment of {amount} on {date}? It will remain in Deleted history. This cannot be undone.',
              )
              .replaceAll('{amount}', Formatters.currency(entry.amount))
              .replaceAll('{date}', entry.date),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.tr('no_label', defaultValue: 'No')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.tr('delete_057', defaultValue: 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref
        .read(paymentControllerProvider.notifier)
        .deletePayment(
          paymentId: entry.paymentId,
          customerId: widget.customerId,
        );
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(
        context,
        l10n.tr('payment_deleted_toast', defaultValue: 'Payment deleted'),
      );
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(paymentControllerProvider).error ??
              l10n.tr('delete_failed_toast', defaultValue: 'Delete failed'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).role;
    final canCollect =
        role == AppUserRole.vendor || role == AppUserRole.driver;

    final query = CustomerPaymentQuery(
      customerId: widget.customerId,
      year: _year,
      month: _month,
    );
    if (_lastQuery != query) {
      _lastQuery = query;
      _resetPagination();
    }
    final historyAsync = ref.watch(customerPaymentHistoryProvider(query));

    final data = historyAsync.value;
    // Later pages belong to the same ledger snapshot as the first page.
    if (!identical(_firstPage, data)) {
      _firstPage = data;
      _resetPagination();
    }
    final monthLabel =
        DateFormat('MMMM yyyy').format(DateTime(_year, _month, 1));

    final body = Column(
      children: [
        if (widget.embedded && role == AppUserRole.vendor)
          DeletedButton(customerId: widget.customerId, payments: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Container(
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
                  onPressed: () => _shiftMonth(-1),
                ),
                Text(
                  monthLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.controlNavy,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => _shiftMonth(1),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: historyAsync.when(
            loading: () =>
                const McLoadingShimmer(itemCount: 4, itemHeight: 84),
            error: (err, _) => McErrorView(
              message: extractErrorMessage(err),
              onRetry: () {
                setState(_resetPagination);
                ref.invalidate(customerPaymentHistoryProvider);
              },
            ),
            data: (res) {
              final ledger = res.monthlyLedger;
              final page1Ids = res.items.map((e) => e.paymentId).toSet();
              final items = [
                ...res.items,
                ..._extraItems.where((e) => !page1Ids.contains(e.paymentId)),
              ];
              final hasMore = items.length < res.total;
              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Monthly Ledger Summary',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              _LedgerCell(
                                label: 'Opening',
                                value: Formatters.currency(ledger.openingBalance),
                              ),
                              _LedgerCell(
                                label: 'Sales',
                                value: Formatters.currency(ledger.monthPurchase),
                              ),
                              _LedgerCell(
                                label: 'Paid',
                                value: Formatters.currency(ledger.monthPaid),
                                valueColor: AppColors.activeGreen,
                              ),
                              _LedgerCell(
                                label: 'Closing',
                                value: Formatters.currency(ledger.closingBalance),
                                valueColor: ledger.closingBalance > 0
                                    ? AppColors.danger
                                    : AppColors.activeGreen,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (items.isEmpty)
                    const McEmptyState(
                      title: 'No payments in this month',
                      subtitle: 'Tap + below to record a payment.',
                      icon: Icons.payments_outlined,
                    )
                  else ...[
                    ...items.map((item) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.activeGreenBg,
                            child: const Icon(
                              Icons.currency_rupee_rounded,
                              color: AppColors.activeGreen,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            Formatters.currency(item.amount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.controlNavy,
                            ),
                          ),
                          subtitle: Text(
                            '${item.date} • ${item.paymentMode.toUpperCase()}'
                            '${item.paymentText.isNotEmpty ? ' • ${item.paymentText}' : ''}',
                          ),
                          trailing: (item.canEdit || item.canDelete)
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (item.canEdit)
                                      IconButton(
                                        tooltip: 'Edit Payment',
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 19,
                                          color: AppColors.primaryBlue,
                                        ),
                                        onPressed: () =>
                                            showCollectPaymentSheet(
                                          context,
                                          customerId: widget.customerId,
                                          customerName: res.customerName,
                                          customerContact: res.customerContact,
                                          existing: item,
                                        ),
                                      ),
                                    if (item.canDelete)
                                      IconButton(
                                        tooltip: 'Delete Payment',
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 19,
                                          color: AppColors.danger,
                                        ),
                                        onPressed: () => _confirmDelete(item),
                                      ),
                                  ],
                                )
                              : null,
                        ),
                      );
                    }),
                    if (hasMore)
                      McLoadMoreFooter(
                        loadedCount: items.length,
                        totalCount: res.total,
                        isLoading: _loadingMore,
                        onLoadMore: _loadMore,
                      ),
                  ],
                ],
              );
            },
          ),
        ),
        McFabSummaryBar(
          totalLabel: 'Total Paid',
          totalValue: Formatters.currency(data?.overallSummary.totalPaid ?? 0),
          balanceLabel: (data?.overallSummary.isAdvance ?? false)
              ? 'Advance'
              : 'Pending Due',
          balanceValue: Formatters.currency(
            (data?.overallSummary.isAdvance ?? false)
                ? data!.overallSummary.advanceAmount
                : (data?.overallSummary.pendingAmount ?? 0),
          ),
          onAddPressed: (canCollect && data != null && data.overallSummary.canCollect)
              ? () => showCollectPaymentSheet(
                    context,
                    customerId: widget.customerId,
                    customerName: data.customerName,
                    maxAmount: data.overallSummary.isActive ? null : data.overallSummary.pendingAmount,
                    customerContact: data.customerContact,
                    suggestedAmount: data.overallSummary.pendingAmount > 0
                        ? data.overallSummary.pendingAmount
                        : null,
                  )
              : null,
        ),
      ],
    );

    if (widget.embedded) return body;

    return McScaffold(
      title: data?.customerName.isNotEmpty == true
          ? '${data!.overallSummary.displayName} Payments'
          : 'Payment History',
      actions: [if (role == AppUserRole.vendor) DeletedButton(customerId: widget.customerId, payments: true)],
      body: body,
    );
  }
}

class _LedgerCell extends StatelessWidget {
  const _LedgerCell({
    required this.label,
    required this.value,
    this.valueColor = AppColors.controlNavy,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.slate),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
