import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/launcher_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../customers/data/models/customer_models.dart';
import '../../customers/providers/customer_providers.dart';
import '../data/models/card_models.dart';
import '../providers/card_providers.dart';
import 'customer_monthly_card_screen.dart';

/// Daily Jar Entries screen (Bottom Tab 2): matches Proposed UI Screen 3 + `card.html`.
class DailyEntriesScreen extends ConsumerStatefulWidget {
  const DailyEntriesScreen({super.key});

  @override
  ConsumerState<DailyEntriesScreen> createState() => _DailyEntriesScreenState();
}

class _DailyEntriesScreenState extends ConsumerState<DailyEntriesScreen> {
  final _soldController = TextEditingController(text: '1');
  final _emptyController = TextEditingController(text: '0');

  CustomerItem? _selectedCustomer;
  CustomerProductAssignment? _selectedProduct;
  DateTime _selectedDate = DateTime.now();
  bool _shareOnWhatsApp = true;
  int? _editingCardId;
  int _customerTypeFilter = 0; // 0: All, 1: Regular, 2: Event

  @override
  void dispose() {
    _soldController.dispose();
    _emptyController.dispose();
    super.dispose();
  }

  int get _soldQty => int.tryParse(_soldController.text.trim()) ?? 0;
  int get _emptyQty => int.tryParse(_emptyController.text.trim()) ?? 0;
  String get _isoDate => Formatters.isoDate(_selectedDate);

  void _stepSold(int delta) {
    final next = (_soldQty + delta).clamp(0, 9999);
    setState(() {
      _soldController.text = '$next';
    });
  }

  void _stepEmpty(int delta) {
    final next = (_emptyQty + delta).clamp(0, 9999);
    setState(() {
      _emptyController.text = '$next';
    });
  }

  void _resetForm({bool clearCustomer = false}) {
    setState(() {
      _editingCardId = null;
      _soldController.text = '1';
      _emptyController.text = '0';
      if (clearCustomer) {
        _selectedCustomer = null;
        _selectedProduct = null;
      }
    });
  }

  Future<void> _scanCustomerQr(List<CustomerItem> customers) async {
    final scanned = await context.push<String>(RouteNames.qrScannerPath);
    if (!mounted || scanned == null || scanned.isEmpty) return;

    final digits = scanned.replaceAll(RegExp(r'\D'), '');
    CustomerItem? match;
    for (final c in customers) {
      if ('${c.customerId}' == scanned ||
          (digits.isNotEmpty && (c.contact?.contains(digits) ?? false))) {
        match = c;
        break;
      }
    }

    if (match != null) {
      setState(() {
        _selectedCustomer = match;
        _selectedProduct = null;
        _editingCardId = null;
      });
      McToast.showSuccess(context, 'Selected ${match.name}');
    } else {
      McToast.showError(context, 'No matching active customer for QR');
    }
  }

  Future<void> _submitEntry(CardEntryPreview? preview) async {
    final customer = _selectedCustomer;
    final product = _selectedProduct;
    if (customer == null || product == null) {
      McToast.showError(context, 'Please select a customer and product');
      return;
    }

    final sold = num.tryParse(_soldController.text.trim()) ?? -1;
    final empty = (preview?.returnable ?? true)
        ? (int.tryParse(_emptyController.text.trim()) ?? 0)
        : 0;
    if (sold < 0) {
      McToast.showError(context, 'Enter valid sold quantity');
      return;
    }

    final controller = ref.read(cardControllerProvider.notifier);
    CardEntryItem? saved;
    if (_editingCardId != null) {
      saved = await controller.updateCardEntry(
        _editingCardId!,
        customerId: customer.customerId,
        purchaseCan: sold,
        emptyCan: empty,
        date: _isoDate,
      );
    } else {
      saved = await controller.createCardEntry(
        customerId: customer.customerId,
        productId: product.productId,
        purchaseCan: sold,
        emptyCan: empty,
        date: _isoDate,
      );
    }

    if (!mounted) return;
    final state = ref.read(cardControllerProvider);
    if (state.hasError || saved == null) {
      McToast.showError(
        context,
        extractErrorMessage(state.error ?? 'Failed to save entry'),
      );
      return;
    }

    McToast.showSuccess(
      context,
      _editingCardId != null ? 'Entry updated' : 'Daily entry saved',
    );

    final contact = customer.contact ?? '';
    if (_shareOnWhatsApp && contact.isNotEmpty) {
      final msg =
          'Hello ${customer.name},\nDelivery update (${Formatters.displayDate(_selectedDate)}):\n'
          'Product: ${product.productName}\n'
          'Sold: ${saved.purchaseCan.toStringAsFixed(saved.purchaseCan % 1 == 0 ? 0 : 1)}\n'
          '${saved.returnable ? 'Empty Returned: ${saved.emptyCan}\nBottle Balance: ${saved.balanceCan}\n' : ''}'
          'Amount: ${Formatters.currency(saved.amount)}\n- Monthly Cards';
      await ref.read(launcherServiceProvider).openWhatsApp(
            phoneDigits: contact,
            message: msg,
          );
    }

    _resetForm();
  }

  Future<void> _deleteEntry(CardEntryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Card Entry'),
        content: Text(
          'Delete ${item.productName} entry for ${item.customerName.isEmpty ? 'Customer #${item.customerId}' : item.customerName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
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
          customerId: item.customerId,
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
    final session = ref.watch(sessionProvider);
    final role = session.role;
    final l10n = ref.watch(l10nProvider);

    if (role == AppUserRole.customer) {
      final cid = session.user?.customerId ??
          int.tryParse(session.user?.id ?? '') ??
          0;
      if (cid <= 0) {
        return const McEmptyState(
          title: 'Customer Card Unavailable',
          subtitle: 'Sign in with a valid customer profile to view your card.',
          icon: Icons.credit_card_off_rounded,
        );
      }
      return CustomerMonthlyCardScreen(customerId: cid, embedded: true);
    }

    final customersAsync = ref.watch(allActiveCustomersProvider);
    final dailyAsync = ref.watch(dailyCardsProvider(DailyCardsQuery(date: _isoDate)));
    final cardActionState = ref.watch(cardControllerProvider);
    final isSubmitting = cardActionState.isLoading;

    final customers = customersAsync.value ?? const <CustomerItem>[];
    final currentCustomer = _selectedCustomer != null &&
            customers.any((c) => c.customerId == _selectedCustomer!.customerId)
        ? customers.firstWhere(
            (c) => c.customerId == _selectedCustomer!.customerId,
          )
        : (customers.isNotEmpty ? customers.first : null);

    // Sync default customer cleanly after load.
    if (_selectedCustomer == null && currentCustomer != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedCustomer == null) {
          setState(() => _selectedCustomer = currentCustomer);
        }
      });
    }

    final productsAsync = currentCustomer != null
        ? ref.watch(customerProductsProvider(currentCustomer.customerId))
        : const AsyncData(<CustomerProductAssignment>[]);
    final customerProducts =
        productsAsync.value ?? const <CustomerProductAssignment>[];

    CustomerProductAssignment? activeProduct;
    if (customerProducts.isNotEmpty) {
      final selectedIdx = _selectedProduct == null
          ? -1
          : customerProducts.indexWhere(
              (p) => p.productId == _selectedProduct!.productId,
            );
      activeProduct = selectedIdx >= 0
          ? customerProducts[selectedIdx]
          : customerProducts.firstWhere(
              (p) => p.defaultProduct,
              orElse: () => customerProducts.first,
            );
      if (_selectedProduct?.productId != activeProduct.productId ||
          _selectedProduct?.assignmentId != activeProduct.assignmentId) {
        final resolved = activeProduct;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() => _selectedProduct = resolved);
          }
        });
      }
    } else if (_selectedProduct != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedProduct != null) {
          setState(() => _selectedProduct = null);
        }
      });
    }

    final previewAsync = (currentCustomer != null && activeProduct != null)
        ? ref.watch(
            cardPreviewProvider(
              CardPreviewQuery(
                customerId: currentCustomer.customerId,
                productId: activeProduct.productId,
                date: _isoDate,
              ),
            ),
          )
        : null;
    final preview = previewAsync?.value;
    final isReturnable = preview?.returnable ?? true;
    final projectedBalance = preview?.projectedBalance(
          sold: _soldQty,
          empty: _emptyQty,
        ) ??
        ((currentCustomer?.balanceCan ?? 0) + _soldQty - _emptyQty);

    final dailySummary = dailyAsync.value?.summary ?? const DailyCardsSummary();
    final eventByCustomerId = {
      for (final c in customers) c.customerId: c.eventCustomer,
    };

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(allActiveCustomersProvider);
              ref.invalidate(dailyCardsProvider);
              if (currentCustomer != null) {
                ref.invalidate(
                  customerProductsProvider(currentCustomer.customerId),
                );
                ref.invalidate(cardPreviewProvider);
              }
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              children: [
                // Customer Pill Selector + QR shortcut (Proposed UI Image 1)
                Row(
                  children: [
                    Expanded(
                      child: McDropdownField<CustomerItem>(
                        hintText: l10n.tr(
                          'select_customer',
                          defaultValue: 'Select Customer',
                        ),
                        prefixIcon: Icons.person_outline_rounded,
                        value: currentCustomer,
                        items: customers
                            .map(
                              (c) => DropdownMenuItem<CustomerItem>(
                                value: c,
                                child: Text(
                                  c.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (c) {
                          setState(() {
                            _selectedCustomer = c;
                            _selectedProduct = null;
                            _editingCardId = null;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Material(
                      color: AppColors.skyTint,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                      child: IconButton(
                        tooltip: 'Scan Customer QR',
                        icon: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: AppColors.primaryBlue,
                        ),
                        onPressed: () => _scanCustomerQr(customers),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Entry Form Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _editingCardId != null
                                    ? 'Edit Entry #$_editingCardId'
                                    : l10n.tr(
                                        'add_entry_079',
                                        defaultValue: 'Add Jar Entry',
                                      ),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            if (currentCustomer != null)
                              TextButton.icon(
                                onPressed: () => context.push(
                                  '${RouteNames.customerCardsPath}?id=${currentCustomer.customerId}',
                                ),
                                icon: const Icon(
                                  Icons.calendar_view_month_rounded,
                                  size: 16,
                                ),
                                label: const Text('Monthly Card'),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        McDateField(
                          label: l10n.tr('date', defaultValue: 'Date'),
                          selectedDate: _selectedDate,
                          onDateSelected: (d) => setState(() {
                            _selectedDate = d;
                          }),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        McDropdownField<CustomerProductAssignment>(
                          hintText: l10n.tr(
                            'select_product',
                            defaultValue: 'Select Product',
                          ),
                          prefixIcon: Icons.inventory_2_outlined,
                          value: activeProduct,
                          items: customerProducts
                              .map(
                                (p) =>
                                    DropdownMenuItem<CustomerProductAssignment>(
                                  value: p,
                                  child: Text(
                                    '${p.productName} (${Formatters.currency(p.rate)})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (p) => setState(() {
                            _selectedProduct = p;
                          }),
                        ),
                        if (preview != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              _InfoTag(
                                icon: Icons.currency_rupee_rounded,
                                label:
                                    'Rate ${Formatters.currency(preview.rate)}',
                                color: AppColors.primaryBlue,
                                bgColor: AppColors.skyTint,
                              ),
                              if (preview.checkStock)
                                _InfoTag(
                                  icon: Icons.inventory_rounded,
                                  label: 'Stock: ${preview.currentStock}',
                                  color: preview.currentStock > 0
                                      ? AppColors.activeGreen
                                      : AppColors.danger,
                                  bgColor: preview.currentStock > 0
                                      ? AppColors.activeGreenBg
                                      : AppColors.dangerBg,
                                ),
                              if (preview.pendingOrderQty > 0)
                                _InfoTag(
                                  icon: Icons.shopping_bag_outlined,
                                  label:
                                      'Pending order: ${preview.pendingOrderQty.toInt()}',
                                  color: AppColors.warning,
                                  bgColor: AppColors.warningBg,
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        _StepperRow(
                          icon: Icons.local_drink_outlined,
                          label: l10n.tr('sold', defaultValue: 'Sold'),
                          controller: _soldController,
                          onMinus: () => _stepSold(-1),
                          onPlus: () => _stepSold(1),
                          onChanged: (_) => setState(() {}),
                        ),
                        if (isReturnable) ...[
                          const SizedBox(height: AppSpacing.md),
                          _StepperRow(
                            icon: Icons.recycling_rounded,
                            label: l10n.tr('empty', defaultValue: 'Empty'),
                            controller: _emptyController,
                            onMinus: () => _stepEmpty(-1),
                            onPlus: () => _stepEmpty(1),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm + 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusPill),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.balance_rounded,
                                  color: AppColors.primaryBlue,
                                  size: 20,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    l10n.tr('balance', defaultValue: 'Balance'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.slate,
                                    ),
                                  ),
                                ),
                                if (preview != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: AppSpacing.sm,
                                    ),
                                    child: Text(
                                      'Prev: ${preview.previousBottleBalance}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.mutedText,
                                      ),
                                    ),
                                  ),
                                Text(
                                  '$projectedBalance',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.controlNavy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        InkWell(
                          onTap: () => setState(
                            () => _shareOnWhatsApp = !_shareOnWhatsApp,
                          ),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Checkbox(
                                value: _shareOnWhatsApp,
                                onChanged: (val) => setState(
                                  () => _shareOnWhatsApp = val ?? true,
                                ),
                              ),
                              Text(
                                l10n.tr(
                                  'share_on_whatsapp',
                                  defaultValue: 'Share on WhatsApp',
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.controlNavy,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.chat_rounded,
                                size: 18,
                                color: AppColors.whatsappGreen,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: McPrimaryButton(
                                label: _editingCardId != null
                                    ? l10n.tr('update', defaultValue: 'Update')
                                    : l10n.tr('submit', defaultValue: 'Submit'),
                                isLoading: isSubmitting,
                                onPressed: () => _submitEntry(preview),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: McSecondaryButton(
                                label: l10n.tr('cancel', defaultValue: 'Cancel'),
                                onPressed: () => _resetForm(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Entries (${Formatters.displayDate(_selectedDate)})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                McSegmentedTabs(
                  tabs: const ['All', 'Regular', 'Event'],
                  selectedIndex: _customerTypeFilter,
                  onChanged: (idx) =>
                      setState(() => _customerTypeFilter = idx),
                ),
                const SizedBox(height: AppSpacing.md),
                dailyAsync.when(
                  loading: () =>
                      const McLoadingShimmer(itemCount: 3, itemHeight: 74),
                  error: (err, _) => McErrorView(
                    message: extractErrorMessage(err),
                    onRetry: () => ref.invalidate(dailyCardsProvider),
                  ),
                  data: (res) {
                    final filtered = res.items.where((entry) {
                      if (_customerTypeFilter == 0) return true;
                      final isEvent =
                          eventByCustomerId[entry.customerId] ?? false;
                      return _customerTypeFilter == 2 ? isEvent : !isEvent;
                    }).toList();

                    if (filtered.isEmpty) {
                      return const McEmptyState(
                        title: 'No entries for this date',
                        subtitle: 'Use the form above to record jar deliveries.',
                        icon: Icons.edit_calendar_outlined,
                      );
                    }

                    return Column(
                      children: filtered.map((entry) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: ListTile(
                            onTap: () => context.push(
                              '${RouteNames.customerCardsPath}?id=${entry.customerId}&productId=${entry.productId}',
                            ),
                            leading: CircleAvatar(
                              backgroundColor: AppColors.skyTint,
                              child: Text(
                                Formatters.initials(
                                  entry.customerName.isEmpty
                                      ? '#${entry.customerId}'
                                      : entry.customerName,
                                ),
                                style: const TextStyle(
                                  color: AppColors.primaryBlue,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            title: Text(
                              entry.customerName.isEmpty
                                  ? 'Customer #${entry.customerId}'
                                  : entry.customerName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${entry.productName} • Sold: ${entry.purchaseCan.toInt()}'
                              '${entry.returnable ? ' • Empty: ${entry.emptyCan} • Bal: ${entry.balanceCan}' : ''}'
                              ' • ${Formatters.currency(entry.amount)}',
                            ),
                            trailing: (role == AppUserRole.vendor)
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Edit Entry',
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                          color: AppColors.primaryBlue,
                                        ),
                                        onPressed: () {
                                          CustomerItem? matched;
                                          for (final c in customers) {
                                            if (c.customerId ==
                                                entry.customerId) {
                                              matched = c;
                                              break;
                                            }
                                          }
                                          setState(() {
                                            _editingCardId = entry.cardId;
                                            if (matched != null) {
                                              _selectedCustomer = matched;
                                            }
                                            _soldController.text =
                                                '${entry.purchaseCan.toInt()}';
                                            _emptyController.text =
                                                '${entry.emptyCan}';
                                          });
                                        },
                                      ),
                                      IconButton(
                                        tooltip: 'Delete Entry',
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                          color: AppColors.danger,
                                        ),
                                        onPressed: () => _deleteEntry(entry),
                                      ),
                                    ],
                                  )
                                : const Icon(Icons.chevron_right_rounded),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        McFabSummaryBar(
          totalLabel: l10n.tr('total', defaultValue: 'Total'),
          totalValue:
              '${dailySummary.totalPurchaseCan.toInt()} • ${Formatters.currency(dailySummary.totalAmount)}',
          balanceLabel: l10n.tr('empty', defaultValue: 'Empty'),
          balanceValue: '${dailySummary.totalEmptyCan}',
          onAddPressed: () => _resetForm(),
        ),
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.icon,
    required this.label,
    required this.controller,
    required this.onMinus,
    required this.onPlus,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final TextEditingController controller;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primaryBlue, size: 20),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.slate,
            ),
          ),
        ),
        _RoundStepButton(icon: Icons.remove_rounded, onPressed: onMinus),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: McTextField(
            hintText: '0',
            controller: controller,
            keyboardType: TextInputType.number,
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        _RoundStepButton(icon: Icons.add_rounded, onPressed: onPlus),
      ],
    );
  }
}

class _RoundStepButton extends StatelessWidget {
  const _RoundStepButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.skyTint,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 18, color: AppColors.primaryBlue),
        ),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
