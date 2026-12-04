import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../settings/providers/settings_providers.dart';
import '../data/models/product_models.dart';
import '../providers/product_providers.dart';
import 'product_form_sheet.dart';

/// My Products & Stock Management screen replacing `product.html` with modern UI.
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  int _tabIndex = 0; // 0 = Active, 1 = Suspended
  String _search = '';
  bool _showSearch = false;

  Future<void> _confirmStatusChange(
    VendorProduct product,
    String targetStatus,
    String title,
    String message,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref
        .read(productControllerProvider.notifier)
        .changeStatus(productId: product.id, status: targetStatus);
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Product updated');
    } else {
      final err = ref.read(productControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  Future<void> _assignAll(VendorProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Assign to All Customers'),
        content: Text(
          'Assign "${product.name}" (Rate ${Formatters.currency(product.rate)}) to all active customers who do not have it yet?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Assign'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final count = await ref
        .read(productControllerProvider.notifier)
        .assignToAllCustomers(productId: product.id);
    if (!mounted) return;
    if (count != null) {
      McToast.showSuccess(context, 'Assigned to $count customer(s)');
    } else {
      final err = ref.read(productControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final productsAsync = ref.watch(productsListProvider);
    final stockSettingAsync = ref.watch(stockSettingProvider);

    return McScaffold(
      title: l10n.tr('my_products_003', defaultValue: 'My Products'),
      enableDrawer: true,
      actions: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Stock',
              style: TextStyle(
                color: AppColors.surface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Switch.adaptive(
              value: stockSettingAsync.value ?? false,
              activeThumbColor: AppColors.surface,
              activeTrackColor: AppColors.freshAqua,
              onChanged: (val) async {
                final updated = await ref
                    .read(vendorSettingsControllerProvider.notifier)
                    .toggleStockSetting(val);
                if (context.mounted && updated != null) {
                  McToast.showInfo(
                    context,
                    updated
                        ? 'Stock tracking enabled for orders'
                        : 'Stock tracking disabled',
                  );
                }
              },
            ),
          ],
        ),
        IconButton(
          icon: Icon(
            _showSearch ? Icons.close_rounded : Icons.search_rounded,
            color: AppColors.surface,
          ),
          onPressed: () => setState(() {
            _showSearch = !_showSearch;
            if (!_showSearch) _search = '';
          }),
        ),
      ],
      bottomWidget: productsAsync.whenOrNull(
        data: (result) => McFabSummaryBar(
          leadingIcon: Icons.inventory_2_rounded,
          totalLabel: 'Active Products',
          totalValue: '${result.totalActiveProducts}',
          balanceLabel: 'Total Stock',
          balanceValue: '${result.totalStock}',
          onAddPressed: () => ProductFormSheet.show(context),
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
                if (_showSearch) ...[
                  McTextField(
                    hintText: l10n.tr(
                      'search_by_product_name_075',
                      defaultValue: 'Search by Product Name',
                    ),
                    prefixIcon: Icons.search_rounded,
                    onChanged: (v) =>
                        setState(() => _search = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                McSegmentedTabs(
                  tabs: const ['Active', 'Suspended'],
                  selectedIndex: _tabIndex,
                  onChanged: (idx) => setState(() => _tabIndex = idx),
                ),
              ],
            ),
          ),
          Expanded(
            child: productsAsync.when(
              loading: () => const McLoadingShimmer(itemCount: 4, itemHeight: 110),
              error: (err, _) => McErrorView(
                message: extractErrorMessage(err),
                onRetry: () => ref.invalidate(productsListProvider),
              ),
              data: (result) {
                final list = _tabIndex == 0 ? result.active : result.suspended;
                final filtered = _search.isEmpty
                    ? list
                    : list
                        .where((p) => p.name.toLowerCase().contains(_search))
                        .toList();

                if (filtered.isEmpty) {
                  return McEmptyState(
                    icon: Icons.water_drop_outlined,
                    title: _tabIndex == 0
                        ? 'No active products'
                        : 'No suspended products',
                    subtitle: _tabIndex == 0
                        ? 'Tap + to add your first jar or water product.'
                        : 'Suspended products appear here.',
                    actionLabel: _tabIndex == 0 ? 'Add Product' : null,
                    onAction: _tabIndex == 0
                        ? () => ProductFormSheet.show(context)
                        : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.refresh(productsListProvider.future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final product = filtered[index];
                      return _ProductCard(
                        product: product,
                        onEdit: () =>
                            ProductFormSheet.show(context, existing: product),
                        onStockHistory: () => context.push(
                          '${RouteNames.productStockPath}?id=${product.id}&name=${Uri.encodeComponent(product.name)}',
                        ),
                        onAssignAll: () => _assignAll(product),
                        onToggleStatus: () => product.isActive
                            ? _confirmStatusChange(
                                product,
                                'suspend',
                                'Suspend Product',
                                'Suspend "${product.name}"? You can reactivate it later.',
                              )
                            : _confirmStatusChange(
                                product,
                                'active',
                                'Activate Product',
                                'Reactivate "${product.name}"?',
                              ),
                        onRemove: product.cantDelete
                            ? null
                            : () => _confirmStatusChange(
                                  product,
                                  'removed',
                                  'Delete Product',
                                  'Remove "${product.name}" from your product list?',
                                ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onEdit,
    required this.onStockHistory,
    required this.onAssignAll,
    required this.onToggleStatus,
    this.onRemove,
  });

  final VendorProduct product;
  final VoidCallback onEdit;
  final VoidCallback onStockHistory;
  final VoidCallback onAssignAll;
  final VoidCallback onToggleStatus;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.skyTint,
                  child: const Icon(
                    Icons.water_drop_rounded,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              product.name,
                              style: textTheme.titleMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (product.defaultProduct) ...[
                            const SizedBox(width: AppSpacing.xs),
                            const McStatusBadge(
                              label: 'Default',
                              tone: McBadgeTone.info,
                              showDot: false,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        product.unit,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (action) {
                    switch (action) {
                      case 'edit':
                        onEdit();
                      case 'stock':
                        onStockHistory();
                      case 'assign':
                        onAssignAll();
                      case 'toggle':
                        onToggleStatus();
                      case 'delete':
                        onRemove?.call();
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(
                        value: 'stock', child: Text('Stock History')),
                    if (product.isActive)
                      const PopupMenuItem(
                        value: 'assign',
                        child: Text('Assign to All Customers'),
                      ),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(product.isActive ? 'Suspend' : 'Activate'),
                    ),
                    if (onRemove != null)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Delete',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                _StatChip(
                  label: 'Rate',
                  value: Formatters.currency(product.rate),
                ),
                const SizedBox(width: AppSpacing.sm),
                _StatChip(
                  label: 'Pur. Rate',
                  value: Formatters.currency(product.mrp),
                ),
                const SizedBox(width: AppSpacing.sm),
                _StatChip(
                  label: 'Stock',
                  value: '${product.currentStock}',
                  onTap: onStockHistory,
                ),
                const SizedBox(width: AppSpacing.sm),
                _StatChip(
                  label: 'Empty',
                  value: '${product.todayEmptyCans}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: onTap != null ? AppColors.skyTint : AppColors.background,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: onTap != null
                      ? AppColors.primaryBlue
                      : AppColors.controlNavy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
