import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../customers/data/models/customer_models.dart';
import '../../customers/providers/customer_providers.dart';
import '../data/repositories/billing_repository.dart';
import '../providers/billing_providers.dart';

/// Multi-month Customer Account Statement screen replacing `statement.html`.
class StatementsScreen extends ConsumerStatefulWidget {
  const StatementsScreen({super.key, this.initialCustomerId});

  final int? initialCustomerId;

  @override
  ConsumerState<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends ConsumerState<StatementsScreen> {
  late DateTime _fromMonth;
  late DateTime _toMonth;
  int? _selectedCustomerId;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _fromMonth = DateTime(now.year, now.month, 1);
    _toMonth = DateTime(now.year, now.month, 1);
    _selectedCustomerId = widget.initialCustomerId;
  }

  String _fmtMonth(DateTime d) => DateFormat('yyyy-MM').format(d);

  Future<void> _downloadStatementPdf(int customerId) async {
    setState(() => _isDownloading = true);
    try {
      final bytes = await ref
          .read(billingRepositoryProvider)
          .downloadCustomerStatementPdf(
            customerId: customerId,
            fromMonth: _fmtMonth(_fromMonth),
            toMonth: _fmtMonth(_toMonth),
          );
      await ref.read(fileDownloadServiceProvider).saveAndOpenBytes(
            bytes: bytes,
            filename:
                'statement_${customerId}_${_fmtMonth(_fromMonth)}_to_${_fmtMonth(_toMonth)}.pdf',
          );
      if (mounted) McToast.showSuccess(context, 'Statement PDF saved');
    } catch (err) {
      if (mounted) McToast.showError(context, extractErrorMessage(err));
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final role = session.role;

    int? activeCustomerId = _selectedCustomerId;
    List<CustomerItem> customers = const [];

    if (role == AppUserRole.customer) {
      activeCustomerId = session.user?.customerId ??
          int.tryParse(session.user?.id ?? '') ??
          activeCustomerId;
    } else {
      customers =
          ref.watch(allActiveCustomersProvider).value ?? const <CustomerItem>[];
      if (activeCustomerId == null && customers.isNotEmpty) {
        activeCustomerId = customers.first.customerId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _selectedCustomerId == null) {
            setState(() => _selectedCustomerId = activeCustomerId);
          }
        });
      }
    }

    final statementAsync = (activeCustomerId != null && activeCustomerId > 0)
        ? ref.watch(
            customerStatementProvider(
              StatementQuery(
                customerId: activeCustomerId,
                fromMonth: _fmtMonth(_fromMonth),
                toMonth: _fmtMonth(_toMonth),
              ),
            ),
          )
        : null;

    return McScaffold(
      title: 'Account Statement',
      enableDrawer: true,
      actions: [
        if (activeCustomerId != null && activeCustomerId > 0)
          IconButton(
            tooltip: 'Download Statement PDF',
            icon: _isDownloading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: AppColors.surface,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.download_rounded, color: AppColors.surface),
            onPressed: _isDownloading
                ? null
                : () => _downloadStatementPdf(activeCustomerId!),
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
            child: Column(
              children: [
                if (role != AppUserRole.customer) ...[
                  McDropdownField<int>(
                    hintText: 'Select Customer',
                    prefixIcon: Icons.person_outline_rounded,
                    value: customers.any((c) => c.customerId == activeCustomerId)
                        ? activeCustomerId
                        : null,
                    items: customers
                        .map(
                          (c) => DropdownMenuItem<int>(
                            value: c.customerId,
                            child: Text(c.name, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (id) => setState(() => _selectedCustomerId = id),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Row(
                  children: [
                    Expanded(
                      child: McDateField(
                        label: 'From Month',
                        selectedDate: _fromMonth,
                        onDateSelected: (d) => setState(
                          () => _fromMonth = DateTime(d.year, d.month, 1),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: McDateField(
                        label: 'To Month',
                        selectedDate: _toMonth,
                        onDateSelected: (d) => setState(
                          () => _toMonth = DateTime(d.year, d.month, 1),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: statementAsync == null
                ? const McEmptyState(
                    title: 'Select a customer',
                    subtitle: 'Choose a customer and month range to view statement.',
                    icon: Icons.description_outlined,
                  )
                : statementAsync.when(
                    loading: () =>
                        const McLoadingShimmer(itemCount: 4, itemHeight: 84),
                    error: (err, _) => McErrorView(
                      message: extractErrorMessage(err),
                      onRetry: () => ref.invalidate(customerStatementProvider),
                    ),
                    data: (st) => ListView(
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
                            child: Row(
                              children: [
                                _SummaryCol(
                                  label: 'Opening',
                                  value: Formatters.currency(st.openingBalance),
                                ),
                                _SummaryCol(
                                  label: 'Billed',
                                  value: Formatters.currency(st.totalBilled),
                                ),
                                _SummaryCol(
                                  label: 'Paid',
                                  value: Formatters.currency(st.totalPaid),
                                  color: AppColors.activeGreen,
                                ),
                                _SummaryCol(
                                  label: 'Closing',
                                  value: Formatters.currency(st.closingBalance),
                                  color: st.closingBalance > 0
                                      ? AppColors.danger
                                      : AppColors.activeGreen,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (st.months.isEmpty)
                          const McEmptyState(
                            title: 'No transactions in range',
                            subtitle: 'No deliveries or payments in selected months.',
                            icon: Icons.receipt_long_outlined,
                          )
                        else
                          ...st.months.map(
                            (m) => Card(
                              margin:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: ListTile(
                                title: Text(
                                  m.month,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  'Qty: ${m.monthQty.toInt()} • Billed: ${Formatters.currency(m.monthBilled)} • Paid: ${Formatters.currency(m.monthPaid)}',
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Closing',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.mutedText,
                                      ),
                                    ),
                                    Text(
                                      Formatters.currency(
                                        m.runningClosingBalance,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.controlNavy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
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

class _SummaryCol extends StatelessWidget {
  const _SummaryCol({
    required this.label,
    required this.value,
    this.color = AppColors.controlNavy,
  });

  final String label;
  final String value;
  final Color color;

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
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
