import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../customers/data/models/customer_models.dart';
import '../../customers/providers/customer_providers.dart';
import '../data/models/billing_models.dart';
import '../data/repositories/billing_repository.dart';
import '../providers/billing_providers.dart';

/// GST Invoices list, preview & PDF download screen replacing `invoice.html`.
class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key, this.customerId});

  final int? customerId;

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  Future<void> _downloadPdf(InvoiceListItem inv) async {
    try {
      final bytes =
          await ref.read(billingRepositoryProvider).downloadInvoicePdf(inv.id);
      await ref.read(fileDownloadServiceProvider).saveAndOpenBytes(
            bytes: bytes,
            filename: 'invoice_${inv.invoiceNo}_${inv.customerId}.pdf',
          );
      if (mounted) {
        McToast.showSuccess(context, 'Invoice #${inv.invoiceNo} downloaded');
      }
    } catch (err) {
      if (mounted) {
        await McToast.showPlanAwareError(
          context,
          error: err,
          message: extractErrorMessage(err),
        );
      }
    }
  }

  void _openCreateInvoice() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CreateInvoiceSheet(initialCustomerId: widget.customerId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).role;
    final invoicesAsync = ref.watch(invoicesListProvider(widget.customerId));

    return McScaffold(
      title: 'GST Invoices',
      enableDrawer: true,
      actions: [
        if (role == AppUserRole.vendor)
          IconButton(
            tooltip: 'Create Invoice',
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.surface),
            onPressed: _openCreateInvoice,
          ),
      ],
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(invoicesListProvider),
        child: invoicesAsync.when(
          loading: () => const McLoadingShimmer(itemCount: 4, itemHeight: 80),
          error: (err, _) => McErrorView(
            message: extractErrorMessage(err),
            onRetry: () => ref.invalidate(invoicesListProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return McEmptyState(
                title: 'No invoices generated yet',
                subtitle: role == AppUserRole.vendor
                    ? 'Tap + to preview and generate a GST/Tax Invoice.'
                    : 'Invoices issued by your vendor will appear here.',
                icon: Icons.request_quote_outlined,
                actionLabel: role == AppUserRole.vendor ? 'Create Invoice' : null,
                onAction: role == AppUserRole.vendor ? _openCreateInvoice : null,
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: items.length,
              itemBuilder: (context, idx) {
                final inv = items[idx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: McReportListTile(
                    dateLabel:
                        '${inv.invoiceDate} • FY ${inv.financialYear.isEmpty ? '-' : inv.financialYear}',
                    title:
                        'Invoice #${inv.invoiceNo} • ${inv.customerName ?? 'Customer #${inv.customerId}'}',
                    onDownload: () => _downloadPdf(inv),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _CreateInvoiceSheet extends ConsumerStatefulWidget {
  const _CreateInvoiceSheet({this.initialCustomerId});

  final int? initialCustomerId;

  @override
  ConsumerState<_CreateInvoiceSheet> createState() =>
      _CreateInvoiceSheetState();
}

class _CreateInvoiceSheetState extends ConsumerState<_CreateInvoiceSheet> {
  final _gstController = TextEditingController();
  CustomerItem? _selectedCustomer;
  DateTime _fromDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _toDate = DateTime.now();
  bool _includeGst = true;
  InvoicePreviewData? _preview;
  bool _isPreviewing = false;
  String? _sheetError;

  @override
  void dispose() {
    _gstController.dispose();
    super.dispose();
  }

  Future<void> _handleSheetError(Object err) async {
    final msg = extractErrorMessage(err);
    if (!mounted) return;
    setState(() => _sheetError = msg);
    if (McToast.isPlanLimitError(err, msg)) {
      await McToast.showPlanAwareError(context, error: err, message: msg);
    }
  }

  Future<void> _loadPreview() async {
    final cust = _selectedCustomer;
    if (cust == null) {
      setState(() => _sheetError = 'Select a customer');
      return;
    }
    setState(() {
      _isPreviewing = true;
      _sheetError = null;
    });
    try {
      final res = await ref.read(billingRepositoryProvider).previewInvoice(
            customerId: cust.customerId,
            fromDate: Formatters.isoDate(_fromDate),
            toDate: Formatters.isoDate(_toDate),
            includeGst: _includeGst,
          );
      if (mounted) {
        setState(() {
          _preview = res;
          if ((res.customerGst ?? '').isNotEmpty && _gstController.text.isEmpty) {
            _gstController.text = res.customerGst!;
          }
        });
      }
    } catch (err) {
      await _handleSheetError(err);
    } finally {
      if (mounted) setState(() => _isPreviewing = false);
    }
  }

  Future<void> _createAndDownload() async {
    final cust = _selectedCustomer;
    if (cust == null) {
      setState(() => _sheetError = 'Select a customer');
      return;
    }

    setState(() => _sheetError = null);
    final created = await ref
        .read(billingControllerProvider.notifier)
        .createInvoice(
          customerId: cust.customerId,
          fromDate: Formatters.isoDate(_fromDate),
          toDate: Formatters.isoDate(_toDate),
          includeGst: _includeGst,
          customerGst: _gstController.text.trim(),
        );
    if (!mounted) return;
    if (created == null) {
      final err =
          ref.read(billingControllerProvider).error ?? 'Could not create invoice';
      await _handleSheetError(err);
      return;
    }

    if (created.id != null) {
      try {
        final bytes = await ref
            .read(billingRepositoryProvider)
            .downloadInvoicePdf(created.id!);
        await ref.read(fileDownloadServiceProvider).saveAndOpenBytes(
              bytes: bytes,
              filename: 'invoice_${created.invoiceNo}.pdf',
            );
      } catch (err) {
        await _handleSheetError(err);
        return;
      }
    }
    if (mounted) {
      Navigator.pop(context);
      McToast.showSuccess(context, 'Invoice #${created.invoiceNo} created');
    }
  }

  @override
  Widget build(BuildContext context) {
    final customers =
        ref.watch(allActiveCustomersProvider).value ?? const <CustomerItem>[];
    final isCreating = ref.watch(billingControllerProvider).isLoading;

    if (_selectedCustomer == null &&
        widget.initialCustomerId != null &&
        customers.isNotEmpty) {
      final match = customers.where((c) => c.customerId == widget.initialCustomerId);
      if (match.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _selectedCustomer = match.first);
        });
      }
    }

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
              'Generate Invoice',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            McDropdownField<CustomerItem>(
              hintText: 'Select Customer',
              prefixIcon: Icons.person_outline_rounded,
              value: _selectedCustomer,
              items: customers
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(c.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (c) => setState(() {
                _selectedCustomer = c;
                _gstController.text = c?.gst ?? '';
              }),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: McDateField(
                    label: 'From Date',
                    selectedDate: _fromDate,
                    onDateSelected: (d) => setState(() => _fromDate = d),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: McDateField(
                    label: 'To Date',
                    selectedDate: _toDate,
                    onDateSelected: (d) => setState(() => _toDate = d),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include GST (SGST + CGST)'),
              value: _includeGst,
              onChanged: (v) => setState(() => _includeGst = v),
            ),
            if (_includeGst) ...[
              McTextField(
                labelText: 'Customer GSTIN (optional)',
                hintText: 'Enter customer GST number',
                controller: _gstController,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_sheetError != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm + 2),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.danger,
                      size: 18,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _sheetError!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              children: [
                Expanded(
                  child: McSecondaryButton(
                    label: _isPreviewing ? 'Loading...' : 'Preview',
                    onPressed: _isPreviewing ? null : _loadPreview,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: McPrimaryButton(
                    label: 'Save & PDF',
                    isLoading: isCreating,
                    onPressed: _createAndDownload,
                  ),
                ),
              ],
            ),
            if (_preview != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Card(
                color: AppColors.background,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Preview • ${_preview!.customerName}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Divider(),
                      ..._preview!.lineItems.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.productName} (${item.qty.toInt()} × ${Formatters.currency(item.rate)})',
                                ),
                              ),
                              Text(Formatters.currency(item.amount)),
                            ],
                          ),
                        ),
                      ),
                      if (_preview!.totalTax > 0) ...[
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('SGST + CGST'),
                            Text(Formatters.currency(_preview!.totalTax)),
                          ],
                        ),
                      ],
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Grand Total',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            Formatters.currency(_preview!.grandTotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
