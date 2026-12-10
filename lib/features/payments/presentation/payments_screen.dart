import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../../app/router/route_names.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/launcher_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/payment_models.dart';
import '../data/repositories/payment_repository.dart';
import '../providers/payment_providers.dart';
import 'customer_payment_history_screen.dart';

/// Opens the reusable Collect / Edit Payment bottom sheet.
Future<void> showCollectPaymentSheet(
  BuildContext context, {
  required int customerId,
  required String customerName,
  String? customerContact,
  num? suggestedAmount,
  PaymentEntryItem? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _CollectPaymentSheet(
      customerId: customerId,
      customerName: customerName,
      customerContact: customerContact,
      suggestedAmount: suggestedAmount,
      existing: existing,
    ),
  );
}

/// Opens the UPI ID + Payment Link QR + WhatsApp Payment Request bottom sheet.
Future<void> showUpiPaymentRequestSheet(
  BuildContext context, {
  required CustomerLedgerRow customer,
  String? currentVendorUpiId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _RequestUpiPaymentSheet(
      customer: customer,
      initialUpiId: currentVendorUpiId,
    ),
  );
}

/// Collect Payment & Customer Receivables screen (`/payments`).
class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key, this.initialStatus = 'all'});

  final String initialStatus;

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  final _searchController = TextEditingController();
  late int _statusIndex; // 0: All, 1: Due, 2: Advance
  bool _sortByHighestDue = false;

  @override
  void initState() {
    super.initState();
    _statusIndex = switch (widget.initialStatus) {
      'due' => 1,
      'advance' => 2,
      _ => 0,
    };
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _statusParam => switch (_statusIndex) {
        1 => 'due',
        2 => 'advance',
        _ => 'all',
      };

  Future<void> _editVendorUpiId(String? current) async {
    final upi = await showDialog<String>(
      context: context,
      builder: (ctx) => _VendorUpiDialog(initialValue: current ?? ''),
    );
    if (upi == null || upi.isEmpty || !mounted) return;

    final updated =
        await ref.read(paymentControllerProvider.notifier).saveVendorUpiId(upi);
    if (!mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, 'UPI ID updated to $updated');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(paymentControllerProvider).error ?? 'Invalid UPI ID',
        ),
      );
    }
  }

  Future<void> _exportCsv() async {
    try {
      final csv = await ref.read(paymentRepositoryProvider).exportCsv();
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          text: csv,
          subject: 'Monthly Cards Payment Ledger CSV',
        ),
      );
    } catch (err) {
      if (mounted) {
        McToast.showError(context, extractErrorMessage(err));
      }
    }
  }

  Future<void> _quickWhatsAppReminder(CustomerLedgerRow row) async {
    final result = await ref
        .read(paymentControllerProvider.notifier)
        .remindCustomer(row.customerId);
    if (!mounted) return;
    if (result == null) {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(paymentControllerProvider).error ?? 'Unable to send reminder',
        ),
      );
      return;
    }

    final contact = row.contact ?? '';
    if (contact.isNotEmpty) {
      await ref.read(launcherServiceProvider).openWhatsApp(
            phoneDigits: contact,
            message: result.message,
          );
    } else {
      McToast.showSuccess(context, 'Reminder logged for ${row.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final role = session.role;

    if (role == AppUserRole.customer) {
      final cid = session.user?.customerId ??
          int.tryParse(session.user?.id ?? '') ??
          0;
      return McScaffold(
        title: 'My Payments',
        enableDrawer: true,
        body: cid > 0
            ? CustomerPaymentHistoryScreen(customerId: cid, embedded: true)
            : const McEmptyState(
                title: 'Payment History Unavailable',
                subtitle: 'Sign in with a valid customer account.',
                icon: Icons.payments_outlined,
              ),
      );
    }

    final summaryAsync = ref.watch(
      paymentSummaryProvider(
        PaymentSummaryFilter(
          status: _statusParam,
          search: _searchController.text.trim(),
        ),
      ),
    );
    final summary = summaryAsync.value;
    final totals = summary?.totals ?? const PaymentSummaryTotals();

    return McScaffold(
      title: role == AppUserRole.driver ? 'Payment Collected' : 'Collect Payment',
      enableDrawer: true,
      actions: [
        if (role == AppUserRole.vendor)
          IconButton(
            tooltip: 'Configure UPI ID',
            icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.surface),
            onPressed: () => _editVendorUpiId(summary?.upiId),
          ),
        if (role == AppUserRole.vendor)
          IconButton(
            tooltip: 'Export CSV',
            icon: const Icon(Icons.download_rounded, color: AppColors.surface),
            onPressed: _exportCsv,
          ),
      ],
      bottomWidget: McFabSummaryBar(
        totalLabel: 'Total Due',
        totalValue: Formatters.currency(totals.totalDueAmount),
        balanceLabel: 'Total Adv.',
        balanceValue: Formatters.currency(totals.totalAdvanceAmount),
        leadingIcon: Icons.account_balance_wallet_rounded,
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
                McSegmentedTabs(
                  tabs: const ['All', 'Due', 'Advance'],
                  selectedIndex: _statusIndex,
                  onChanged: (idx) => setState(() => _statusIndex = idx),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: McTextField(
                        hintText: 'Search customer name or phone...',
                        prefixIcon: Icons.search_rounded,
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilterChip(
                      label: const Text('High Due'),
                      selected: _sortByHighestDue,
                      onSelected: (v) => setState(() => _sortByHighestDue = v),
                    ),
                  ],
                ),
                if (summary?.upiId != null && summary!.upiId!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: role == AppUserRole.vendor
                          ? () => _editVendorUpiId(summary.upiId)
                          : null,
                      child: Chip(
                        avatar: const Icon(
                          Icons.verified_outlined,
                          size: 16,
                          color: AppColors.activeGreen,
                        ),
                        label: Text('UPI ID: ${summary.upiId}'),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(paymentSummaryProvider),
              child: summaryAsync.when(
                loading: () =>
                    const McLoadingShimmer(itemCount: 5, itemHeight: 110),
                error: (err, _) => McErrorView(
                  message: extractErrorMessage(err),
                  onRetry: () => ref.invalidate(paymentSummaryProvider),
                ),
                data: (res) {
                  final rows = [...res.items];
                  if (_sortByHighestDue) {
                    rows.sort(
                      (a, b) => b.pendingAmount.compareTo(a.pendingAmount),
                    );
                  }

                  if (rows.isEmpty) {
                    return const McEmptyState(
                      title: 'No payment records',
                      subtitle: 'No matching customer balances found.',
                      icon: Icons.payments_outlined,
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    itemCount: rows.length,
                    itemBuilder: (context, idx) {
                      final row = rows[idx];
                      final (statusText, statusColor, statusBg) = row.isDue
                          ? (
                              'Due ${Formatters.currency(row.pendingAmount)}',
                              AppColors.danger,
                              AppColors.dangerBg,
                            )
                          : row.isAdvance
                              ? (
                                  'Adv ${Formatters.currency(row.advanceAmount)}',
                                  AppColors.activeGreen,
                                  AppColors.activeGreenBg,
                                )
                              : (
                                  'Settled',
                                  AppColors.primaryBlue,
                                  AppColors.skyTint,
                                );

                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppColors.skyTint,
                                    child: Text(
                                      Formatters.initials(row.name),
                                      style: const TextStyle(
                                        color: AppColors.primaryBlue,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          row.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            color: AppColors.controlNavy,
                                          ),
                                        ),
                                        Text(
                                          'Sale: ${Formatters.currency(row.totalPurchase)} • Paid: ${Formatters.currency(row.totalPaid)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.slate,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm + 2,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusBg,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusPill,
                                      ),
                                    ),
                                    child: Text(
                                      statusText,
                                      style: TextStyle(
                                        color: statusColor,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Last Order: ${row.lastOrderDate ?? 'No Sale'} • Last Pay: '
                                '${row.lastPaymentDate != null ? '${Formatters.currency(row.lastPaymentAmount)} (${row.lastPaymentDate})' : 'No Pay'}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.mutedText,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.add_card_rounded,
                                      size: 16,
                                      color: AppColors.primaryBlue,
                                    ),
                                    label: const Text('Add Pay'),
                                    onPressed: () => showCollectPaymentSheet(
                                      context,
                                      customerId: row.customerId,
                                      customerName: row.name,
                                      customerContact: row.contact,
                                      suggestedAmount:
                                          row.pendingAmount > 0 ? row.pendingAmount : null,
                                    ),
                                  ),
                                  if (row.isDue)
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.qr_code_rounded,
                                        size: 16,
                                        color: AppColors.activeGreen,
                                      ),
                                      label: const Text('UPI Request'),
                                      onPressed: () => showUpiPaymentRequestSheet(
                                        context,
                                        customer: row,
                                        currentVendorUpiId: res.upiId,
                                      ),
                                    ),
                                  if (row.isDue)
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.chat_rounded,
                                        size: 16,
                                        color: AppColors.whatsappGreen,
                                      ),
                                      label: const Text('Remind'),
                                      onPressed: () =>
                                          _quickWhatsAppReminder(row),
                                    ),
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.history_rounded,
                                      size: 16,
                                      color: AppColors.slate,
                                    ),
                                    label: const Text('History'),
                                    onPressed: () => context.push(
                                      '${RouteNames.customerPaymentHistoryPath}?id=${row.customerId}',
                                    ),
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectPaymentSheet extends ConsumerStatefulWidget {
  const _CollectPaymentSheet({
    required this.customerId,
    required this.customerName,
    this.customerContact,
    this.suggestedAmount,
    this.existing,
  });

  final int customerId;
  final String customerName;
  final String? customerContact;
  final num? suggestedAmount;
  final PaymentEntryItem? existing;

  @override
  ConsumerState<_CollectPaymentSheet> createState() =>
      _CollectPaymentSheetState();
}

class _CollectPaymentSheetState extends ConsumerState<_CollectPaymentSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  late DateTime _selectedDate;
  String _paymentMode = 'cash';
  bool _shareOnWhatsApp = true;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _amountController.text = e.amount % 1 == 0
          ? '${e.amount.toInt()}'
          : e.amount.toStringAsFixed(2);
      _noteController.text = e.paymentText;
      _paymentMode = e.paymentMode.isEmpty ? 'cash' : e.paymentMode;
      _selectedDate = DateTime.tryParse(e.date) ?? DateTime.now();
    } else {
      _selectedDate = DateTime.now();
      if (widget.suggestedAmount != null && widget.suggestedAmount! > 0) {
        final val = widget.suggestedAmount!;
        _amountController.text =
            val % 1 == 0 ? '${val.toInt()}' : val.toStringAsFixed(2);
      }
      _noteController.text = 'Cash';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0) {
      McToast.showError(context, 'Enter valid payment amount');
      return;
    }

    final controller = ref.read(paymentControllerProvider.notifier);
    PaymentEntryItem? saved;
    if (widget.existing != null) {
      saved = await controller.updatePayment(
        widget.existing!.paymentId,
        customerId: widget.customerId,
        amount: amount,
        date: Formatters.isoDate(_selectedDate),
        paymentMode: _paymentMode,
        paymentText: _noteController.text.trim(),
      );
    } else {
      saved = await controller.recordPayment(
        customerId: widget.customerId,
        amount: amount,
        date: Formatters.isoDate(_selectedDate),
        paymentMode: _paymentMode,
        paymentText: _noteController.text.trim(),
      );
    }

    if (!mounted) return;
    if (saved == null) {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(paymentControllerProvider).error ?? 'Payment failed',
        ),
      );
      return;
    }

    McToast.showSuccess(
      context,
      widget.existing != null ? 'Payment updated' : 'Payment recorded',
    );

    final contact = widget.customerContact ?? '';
    if (_shareOnWhatsApp && contact.isNotEmpty) {
      final msg =
          'Hello ${widget.customerName},\nPayment received: ${Formatters.currency(saved.amount)}\n'
          'Date: ${saved.date}\nMode: ${saved.paymentMode.toUpperCase()}\n- Monthly Cards';
      await ref.read(launcherServiceProvider).openWhatsApp(
            phoneDigits: contact,
            message: msg,
          );
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(paymentControllerProvider).isLoading;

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
              widget.existing != null
                  ? 'Edit Payment • ${widget.customerName}'
                  : 'Collect Payment • ${widget.customerName}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Amount (₹)',
              hintText: 'Enter amount received',
              prefixIcon: Icons.currency_rupee_rounded,
              controller: _amountController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            McDateField(
              label: 'Payment Date',
              selectedDate: _selectedDate,
              onDateSelected: (d) => setState(() => _selectedDate = d),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Payment Mode',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.slate,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: ['cash', 'online', 'upi', 'cheque'].map((mode) {
                return ChoiceChip(
                  label: Text(mode.toUpperCase()),
                  selected: _paymentMode == mode,
                  onSelected: (_) => setState(() {
                    _paymentMode = mode;
                    if (_noteController.text.isEmpty ||
                        ['cash', 'online', 'upi', 'cheque']
                            .contains(_noteController.text.toLowerCase())) {
                      _noteController.text =
                          mode[0].toUpperCase() + mode.substring(1);
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Note / Reference',
              hintText: 'Cash / UPI Ref / Cheque No.',
              prefixIcon: Icons.notes_rounded,
              controller: _noteController,
            ),
            const SizedBox(height: AppSpacing.sm),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _shareOnWhatsApp,
              onChanged: (v) => setState(() => _shareOnWhatsApp = v ?? true),
              title: const Text('Share receipt on WhatsApp'),
              secondary: const Icon(
                Icons.chat_rounded,
                color: AppColors.whatsappGreen,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            McPrimaryButton(
              label: widget.existing != null ? 'Update Payment' : 'Save Payment',
              isLoading: isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestUpiPaymentSheet extends ConsumerStatefulWidget {
  const _RequestUpiPaymentSheet({
    required this.customer,
    this.initialUpiId,
  });

  final CustomerLedgerRow customer;
  final String? initialUpiId;

  @override
  ConsumerState<_RequestUpiPaymentSheet> createState() =>
      _RequestUpiPaymentSheetState();
}

class _RequestUpiPaymentSheetState
    extends ConsumerState<_RequestUpiPaymentSheet> {
  final _upiController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  PaymentLinkResult? _generatedLink;

  @override
  void initState() {
    super.initState();
    _upiController.text = widget.initialUpiId ?? '';
    if (widget.customer.pendingAmount > 0) {
      final due = widget.customer.pendingAmount;
      _amountController.text =
          due % 1 == 0 ? '${due.toInt()}' : due.toStringAsFixed(2);
    }
    _noteController.text = '${widget.customer.name} Water Bill';
  }

  @override
  void dispose() {
    _upiController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _generateLink() async {
    final upi = _upiController.text.trim();
    if (upi.isEmpty || !upi.contains('@')) {
      McToast.showError(context, 'Enter a valid UPI ID (example@bank)');
      return;
    }

    final amount = double.tryParse(_amountController.text.trim());
    final link = await ref
        .read(paymentControllerProvider.notifier)
        .createPaymentLink(
          customerId: widget.customer.customerId,
          amount: (amount != null && amount > 0) ? amount : null,
          upiId: upi,
          note: _noteController.text.trim(),
        );
    if (!mounted) return;
    if (link == null) {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(paymentControllerProvider).error ?? 'Could not create UPI link',
        ),
      );
      return;
    }
    setState(() => _generatedLink = link);
    McToast.showSuccess(context, 'UPI Payment link generated');
  }

  Future<void> _shareViaWhatsApp() async {
    final link = _generatedLink;
    if (link == null) return;
    final reminder = await ref
        .read(paymentControllerProvider.notifier)
        .remindCustomer(widget.customer.customerId);
    final baseMsg = reminder?.message ??
        'Hi ${widget.customer.name}, your water bill of ${Formatters.currency(widget.customer.pendingAmount)} is pending.';
    final fullMsg = '$baseMsg\n\nPay via UPI:\n${link.upiUri}';

    if (!mounted) return;
    final contact = widget.customer.contact ?? '';
    if (contact.isNotEmpty) {
      await ref.read(launcherServiceProvider).openWhatsApp(
            phoneDigits: contact,
            message: fullMsg,
          );
    } else {
      await SharePlus.instance.share(ShareParams(text: fullMsg));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(paymentControllerProvider).isLoading;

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
              'UPI Request • ${widget.customer.name}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Your UPI ID',
              hintText: 'merchant@upi',
              prefixIcon: Icons.account_balance_rounded,
              controller: _upiController,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: McTextField(
                    labelText: 'Amount (₹)',
                    hintText: 'Amount',
                    prefixIcon: Icons.currency_rupee_rounded,
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: McTextField(
                    labelText: 'Note',
                    hintText: 'Bill note',
                    controller: _noteController,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            McPrimaryButton(
              label: _generatedLink == null
                  ? 'Generate UPI Link & QR'
                  : 'Regenerate UPI Link',
              icon: Icons.qr_code_2_rounded,
              isLoading: isLoading,
              onPressed: _generateLink,
            ),
            if (_generatedLink != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: QrImageView(
                    data: _generatedLink!.upiUri,
                    size: 180,
                    backgroundColor: AppColors.surface,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SelectableText(
                _generatedLink!.upiUri,
                style: const TextStyle(fontSize: 12, color: AppColors.slate),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.whatsappGreen,
                    ),
                    onPressed: _shareViaWhatsApp,
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: const Text('Send on WhatsApp'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await ref
                          .read(launcherServiceProvider)
                          .launchUpiUri(_generatedLink!.upiUri);
                      if (!ok && context.mounted) {
                        McToast.showError(context, 'No UPI app available on device');
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Open UPI App'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: _generatedLink!.upiUri),
                      );
                      McToast.showSuccess(context, 'UPI link copied');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy URI'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VendorUpiDialog extends StatefulWidget {
  const _VendorUpiDialog({required this.initialValue});

  final String initialValue;

  @override
  State<_VendorUpiDialog> createState() => _VendorUpiDialogState();
}

class _VendorUpiDialogState extends State<_VendorUpiDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Vendor UPI ID'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter your UPI ID (e.g., shopname@upi) to generate direct UPI payment links & QR codes.',
            style: TextStyle(fontSize: 13, color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.md),
          McTextField(
            labelText: 'UPI ID',
            hintText: 'merchant@bank',
            prefixIcon: Icons.qr_code_rounded,
            controller: _ctrl,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
