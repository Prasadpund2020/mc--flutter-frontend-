import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/asset_models.dart';
import '../data/repositories/asset_repository.dart';
import '../providers/asset_providers.dart';

/// Customer Deposits & Dispensers screen replacing `deposit.html` & `dispenser.html`.
class AssetsTrackingScreen extends ConsumerStatefulWidget {
  const AssetsTrackingScreen({super.key, this.initialTab = 0});

  final int initialTab; // 0: Deposits, 1: Dispensers

  @override
  ConsumerState<AssetsTrackingScreen> createState() =>
      _AssetsTrackingScreenState();
}

class _AssetsTrackingScreenState extends ConsumerState<AssetsTrackingScreen> {
  final _searchController = TextEditingController();
  late int _tabIndex;
  bool _downloadingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _editValue(CustomerAssetItem item, {required bool isDeposit}) async {
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => _AssetAmountDialog(
        title: isDeposit ? 'Update Deposit' : 'Update Dispenser Count',
        labelText: isDeposit ? 'Deposit Amount (₹)' : 'Number of Dispensers',
        hintText: isDeposit ? 'Amount' : 'Count',
        initialValue: isDeposit
            ? (item.deposit % 1 == 0
                ? '${item.deposit.toInt()}'
                : item.deposit.toStringAsFixed(2))
            : '${item.dispenser}',
      ),
    );
    if (raw == null || !mounted) return;

    final controller = ref.read(assetControllerProvider.notifier);
    bool success;
    if (isDeposit) {
      final val = double.tryParse(raw) ?? -1;
      if (val < 0) {
        McToast.showError(context, 'Enter valid deposit amount');
        return;
      }
      success = await controller.updateDeposit(item.id, val);
    } else {
      final val = int.tryParse(raw) ?? -1;
      if (val < 0) {
        McToast.showError(context, 'Enter valid dispenser count');
        return;
      }
      success = await controller.updateDispenser(item.id, val);
    }

    if (!mounted) return;
    if (success) {
      McToast.showSuccess(context, isDeposit ? 'Deposit updated' : 'Dispensers updated');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(assetControllerProvider).error ?? 'Update failed',
        ),
      );
    }
  }

  Future<void> _returnOrCollect(
    CustomerAssetItem item, {
    required bool isDeposit,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isDeposit ? 'Return Deposit' : 'Collect Dispensers'),
        content: Text(
          isDeposit
              ? 'Mark ${Formatters.currency(item.deposit)} deposit for ${item.customerName} as returned?'
              : 'Mark ${item.dispenser} dispenser(s) for ${item.customerName} as collected?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isDeposit ? 'Return' : 'Collect'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final controller = ref.read(assetControllerProvider.notifier);
    final success = isDeposit
        ? await controller.returnDeposit(item.id)
        : await controller.collectDispenser(item.id);
    if (!mounted) return;
    if (success) {
      McToast.showSuccess(
        context,
        isDeposit ? 'Deposit marked returned' : 'Dispensers collected',
      );
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(assetControllerProvider).error ?? 'Action failed',
        ),
      );
    }
  }

  Future<void> _downloadDepositsPdf() async {
    if (_downloadingPdf) return;
    setState(() => _downloadingPdf = true);
    try {
      final query = _searchController.text.trim();
      final bytes = await ref
          .read(assetRepositoryProvider)
          .downloadDepositsPdf(search: query.isEmpty ? null : query);
      await ref.read(fileDownloadServiceProvider).saveAndOpenBytes(
            bytes: bytes,
            filename: 'deposits_report.pdf',
          );
      if (mounted) {
        McToast.showSuccess(context, 'Deposits PDF downloaded');
      }
    } catch (err) {
      if (mounted) {
        McToast.showError(context, extractErrorMessage(err));
      }
    } finally {
      if (mounted) setState(() => _downloadingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).role;
    final isVendor = role == AppUserRole.vendor;
    final query = _searchController.text.trim();
    final isDepositTab = _tabIndex == 0;

    final dataAsync = isDepositTab
        ? ref.watch(depositsListProvider(query))
        : ref.watch(dispensersListProvider(query));
    final summary = dataAsync.value;

    return McScaffold(
      title: isDepositTab ? 'Deposits' : 'Dispensers',
      enableDrawer: true,
      actions: [
        if (isDepositTab)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: Tooltip(
              message: 'Download PDF',
              child: TextButton.icon(
                onPressed: _downloadingPdf ? null : _downloadDepositsPdf,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.surface,
                  backgroundColor: AppColors.surface.withValues(alpha: 0.16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: _downloadingPdf
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.surface,
                        ),
                      )
                    : const Icon(
                        Icons.download_rounded,
                        size: 16,
                        color: AppColors.surface,
                      ),
                label: Text(
                  _downloadingPdf ? 'Downloading...' : 'Download PDF',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.surface,
                  ),
                ),
              ),
            ),
          ),
      ],
      bottomWidget: McFabSummaryBar(
        totalLabel: isDepositTab ? 'Total Deposit' : 'Total Dispensers',
        totalValue: isDepositTab
            ? Formatters.currency(summary?.totalDeposit ?? 0)
            : '${summary?.totalDispensers ?? 0}',
        balanceLabel: 'Customers',
        balanceValue: '${summary?.totalRecords ?? 0}',
        leadingIcon: isDepositTab
            ? Icons.savings_outlined
            : Icons.water_damage_outlined,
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
                  tabs: const ['Deposits', 'Dispensers'],
                  selectedIndex: _tabIndex,
                  onChanged: (idx) => setState(() => _tabIndex = idx),
                ),
                const SizedBox(height: AppSpacing.sm),
                McTextField(
                  hintText: 'Search by customer, product or driver...',
                  prefixIcon: Icons.search_rounded,
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(depositsListProvider);
                ref.invalidate(dispensersListProvider);
              },
              child: dataAsync.when(
                loading: () =>
                    const McLoadingShimmer(itemCount: 4, itemHeight: 88),
                error: (err, _) => McErrorView(
                  message: extractErrorMessage(err),
                  onRetry: () {
                    ref.invalidate(depositsListProvider);
                    ref.invalidate(dispensersListProvider);
                  },
                ),
                data: (res) {
                  if (res.items.isEmpty) {
                    return McEmptyState(
                      title: isDepositTab
                          ? 'No active deposits'
                          : 'No assigned dispensers',
                      subtitle: isDepositTab
                          ? 'Customers with security deposits appear here.'
                          : 'Customers holding water dispensers appear here.',
                      icon: isDepositTab
                          ? Icons.savings_outlined
                          : Icons.water_damage_outlined,
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    itemCount: res.items.length,
                    itemBuilder: (context, idx) {
                      final item = res.items[idx];
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.skyTint,
                                child: Text(
                                  Formatters.initials(item.customerName),
                                  style: const TextStyle(
                                    color: AppColors.primaryBlue,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.customerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.controlNavy,
                                      ),
                                    ),
                                    Text(
                                      '${item.productName}'
                                      '${item.driverName != null ? ' • Driver: ${item.driverName}' : ''}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.slate,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    isDepositTab
                                        ? Formatters.currency(item.deposit)
                                        : '${item.dispenser} pcs',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryBlue,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (isVendor)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Edit',
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                            color: AppColors.primaryBlue,
                                          ),
                                          onPressed: () => _editValue(
                                            item,
                                            isDeposit: isDepositTab,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip:
                                              isDepositTab ? 'Return' : 'Collect',
                                          icon: const Icon(
                                            Icons.assignment_return_outlined,
                                            size: 18,
                                            color: AppColors.activeGreen,
                                          ),
                                          onPressed: () => _returnOrCollect(
                                            item,
                                            isDeposit: isDepositTab,
                                          ),
                                        ),
                                      ],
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

class _AssetAmountDialog extends StatefulWidget {
  const _AssetAmountDialog({
    required this.title,
    required this.labelText,
    required this.hintText,
    required this.initialValue,
  });

  final String title;
  final String labelText;
  final String hintText;
  final String initialValue;

  @override
  State<_AssetAmountDialog> createState() => _AssetAmountDialogState();
}

class _AssetAmountDialogState extends State<_AssetAmountDialog> {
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
      title: Text(widget.title),
      content: McTextField(
        labelText: widget.labelText,
        hintText: widget.hintText,
        controller: _ctrl,
        keyboardType: TextInputType.number,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: const Text('Update'),
        ),
      ],
    );
  }
}
