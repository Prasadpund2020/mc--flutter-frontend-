import '../../../core/services/pending_save.dart';
import 'jar_conflict_dialog.dart';
import 'package:flutter/services.dart';
import '../../products/providers/product_providers.dart';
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
import '../../customers/presentation/qr_scanner_screen.dart';
import '../../customers/providers/customer_providers.dart';
import '../../payments/presentation/payment_method_fields.dart';
import '../data/models/card_models.dart';
import '../providers/card_providers.dart';
import 'customer_monthly_card_screen.dart';

/// Opens the Quick Delivery Entry bottom sheet (optionally pre-filled from an order).
Future<bool?> showQuickEntrySheet(
  BuildContext context, {
  required CustomerItem customer,
  required DateTime initialDate,
  int? orderId,
  int? initialProductId,
  num? initialPurchaseQty,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusLg + 4),
      ),
    ),
    builder: (ctx) => _QuickEntrySheet(
      customer: customer,
      initialDate: initialDate,
      orderId: orderId,
      initialProductId: initialProductId,
      initialPurchaseQty: initialPurchaseQty,
    ),
  );
}

enum _CardSortField { sold, empty, balance, pendingPay }

/// Daily Jar Entries screen (Bottom Tab 2): searchable customer cards with quick `+` entry sheet.
class DailyEntriesScreen extends ConsumerStatefulWidget {
  const DailyEntriesScreen({super.key});

  @override
  ConsumerState<DailyEntriesScreen> createState() => _DailyEntriesScreenState();
}

class _DailyEntriesScreenState extends ConsumerState<DailyEntriesScreen> {
  final _searchCtrl = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  int _customerTypeTab = 0; // 0: Regular Customer, 1: Event Organiser
  String _search = '';
  _CardSortField? _sortField;
  bool _sortDesc = true;
  bool _onlyDue = false;
  bool _onlyEnteredToday = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String get _isoDate => Formatters.isoDate(_selectedDate);
  bool get _isToday => _isoDate == Formatters.isoDate(DateTime.now());

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _toggleSort(_CardSortField field) {
    setState(() {
      if (_sortField != field) {
        _sortField = field;
        _sortDesc = true;
      } else if (_sortDesc) {
        _sortDesc = false;
      } else {
        _sortField = null;
      }
    });
  }

  Future<void> _scanCustomerQr(List<CustomerItem> customers) async {
    final scanned = await QrScannerScreen.show(context);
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
      await _openQuickEntrySheet(customer: match);
    } else {
      McToast.showError(context, 'No matching active customer for QR');
    }
  }

  Future<void> _openQuickEntrySheet({
    required CustomerItem customer,
  }) async {
    final saved = await showQuickEntrySheet(
      context,
      customer: customer,
      initialDate: _selectedDate,
    );

    if (saved == true && mounted) {
      ref.invalidate(allActiveCustomersProvider);
      ref.invalidate(dailyCardsProvider);
      McToast.showSuccess(context, 'Daily entry saved');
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
    final dailyAsync = ref.watch(
      dailyCardsProvider(DailyCardsQuery(date: _isoDate)),
    );
    final customers = customersAsync.value ?? const <CustomerItem>[];
    final dailyEntries = dailyAsync.value?.items ?? const <CardEntryItem>[];

    // Aggregate selected date entries per customer so non-today dates stay accurate too.
    final soldByCustomer = <int, double>{};
    final emptyByCustomer = <int, int>{};
    final productsByCustomer = <int, List<String>>{};
    for (final e in dailyEntries) {
      soldByCustomer[e.customerId] =
          (soldByCustomer[e.customerId] ?? 0) + e.purchaseCan;
      emptyByCustomer[e.customerId] =
          (emptyByCustomer[e.customerId] ?? 0) + e.emptyCan;
      if (e.productName.isNotEmpty) {
        productsByCustomer.putIfAbsent(e.customerId, () => []);
        if (!productsByCustomer[e.customerId]!.contains(e.productName)) {
          productsByCustomer[e.customerId]!.add(e.productName);
        }
      }
    }

    int soldFor(CustomerItem c) => _isToday
        ? (c.summary?.todaySold ?? (soldByCustomer[c.customerId]?.toInt() ?? 0))
        : (soldByCustomer[c.customerId]?.toInt() ?? 0);

    int emptyFor(CustomerItem c) => _isToday
        ? (c.summary?.todayEmpty ?? (emptyByCustomer[c.customerId] ?? 0))
        : (emptyByCustomer[c.customerId] ?? 0);

    int balanceFor(CustomerItem c) =>
        c.summary?.bottleBalance ?? c.balanceCan;

    num pendingFor(CustomerItem c) {
      final s = c.summary;
      if (s == null) return c.dueAmount;
      return s.paymentStatus == 'advance' ? -s.paymentBalance : s.paymentBalance;
    }

    final q = _search.trim().toLowerCase();
    final wantEvent = _customerTypeTab == 1;
    final filtered = customers.where((c) {
      if (c.eventCustomer != wantEvent) return false;
      if (q.isNotEmpty) {
        final nameMatch = c.name.toLowerCase().contains(q);
        final phoneMatch = (c.contact ?? '').toLowerCase().contains(q);
        if (!nameMatch && !phoneMatch) return false;
      }
      if (_onlyDue && pendingFor(c) <= 0) return false;
      if (_onlyEnteredToday && soldFor(c) <= 0 && emptyFor(c) <= 0) return false;
      return true;
    }).toList();

    if (_sortField != null) {
      filtered.sort((a, b) {
        final cmp = switch (_sortField!) {
          _CardSortField.sold => soldFor(a).compareTo(soldFor(b)),
          _CardSortField.empty => emptyFor(a).compareTo(emptyFor(b)),
          _CardSortField.balance => balanceFor(a).compareTo(balanceFor(b)),
          _CardSortField.pendingPay => pendingFor(a).compareTo(pendingFor(b)),
        };
        return _sortDesc ? -cmp : cmp;
      });
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: McTextField(
                      controller: _searchCtrl,
                      hintText: l10n.tr(
                        'search_by_customer_032',
                        defaultValue: 'Search by Customer',
                      ),
                      prefixIcon: Icons.search_rounded,
                      suffixWidget: _search.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _search = '');
                              },
                            )
                          : null,
                      onChanged: (v) => setState(() => _search = v),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm + 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: AppColors.primaryBlue,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _isToday
                                ? 'Today'
                                : Formatters.displayDate(_selectedDate)
                                    .substring(0, 6),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.controlNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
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
              const SizedBox(height: AppSpacing.sm + 2),
              McSegmentedTabs(
                tabs: [
                  l10n.tr(
                    'regular_customer_033',
                    defaultValue: 'Regular Customer',
                  ),
                  l10n.tr(
                    'event_organiser_034',
                    defaultValue: 'Event Organiser',
                  ),
                ],
                selectedIndex: _customerTypeTab,
                onChanged: (idx) => setState(() => _customerTypeTab = idx),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _SortFilterChip(
                      label: l10n.tr('sold_029', defaultValue: 'Sold'),
                      active: _sortField == _CardSortField.sold,
                      descending: _sortDesc,
                      onTap: () => _toggleSort(_CardSortField.sold),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    _SortFilterChip(
                      label: l10n.tr('empty_030', defaultValue: 'Empty').trim(),
                      active: _sortField == _CardSortField.empty,
                      descending: _sortDesc,
                      onTap: () => _toggleSort(_CardSortField.empty),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    _SortFilterChip(
                      label: l10n.tr('balance_031', defaultValue: 'Balance'),
                      active: _sortField == _CardSortField.balance,
                      descending: _sortDesc,
                      onTap: () => _toggleSort(_CardSortField.balance),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    _SortFilterChip(
                      label: l10n.tr('pend_pay_036', defaultValue: 'Pend. Pay.'),
                      active: _sortField == _CardSortField.pendingPay,
                      descending: _sortDesc,
                      onTap: () => _toggleSort(_CardSortField.pendingPay),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    _ToggleFilterChip(
                      label: 'Due Only',
                      selected: _onlyDue,
                      onTap: () => setState(() => _onlyDue = !_onlyDue),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    _ToggleFilterChip(
                      label: 'Entered',
                      selected: _onlyEnteredToday,
                      onTap: () => setState(
                        () => _onlyEnteredToday = !_onlyEnteredToday,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(allActiveCustomersProvider);
              ref.invalidate(dailyCardsProvider);
            },
            child: customersAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: McLoadingShimmer(itemCount: 5, itemHeight: 110),
              ),
              error: (err, _) => McErrorView(
                message: extractErrorMessage(err),
                onRetry: () => ref.invalidate(allActiveCustomersProvider),
              ),
              data: (_) {
                if (filtered.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    children: [
                      McEmptyState(
                        title: _search.isNotEmpty || _onlyDue || _onlyEnteredToday
                            ? 'No matching customers'
                            : 'No active customers',
                        subtitle: _search.isNotEmpty || _onlyDue || _onlyEnteredToday
                            ? 'Try clearing search or filter chips.'
                            : 'Add customers first to manage daily jar cards.',
                        icon: Icons.credit_card_outlined,
                      ),
                    ],
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final customer = filtered[index];
                    final sold = soldFor(customer);
                    final empty = emptyFor(customer);
                    final balance = balanceFor(customer);
                    final summary = customer.summary;
                    final isAdvance = summary?.paymentStatus == 'advance';
                    final payAmt = summary?.paymentBalance ?? customer.dueAmount;
                    final productTags = _isToday
                        ? (summary?.todayProducts ?? const <String>[])
                        : (productsByCustomer[customer.customerId] ??
                            const <String>[]);

                    return _CustomerDailyCard(
                      customer: customer,
                      sold: sold,
                      empty: empty,
                      balance: balance,
                      paymentAmount: payAmt,
                      isAdvance: isAdvance,
                      productLabel:
                          productTags.isNotEmpty ? productTags.first : '',
                      onCall: () {
                        final phone = customer.contact?.trim() ?? '';
                        if (phone.isEmpty) {
                          McToast.showInfo(context, 'No mobile number saved');
                          return;
                        }
                        ref.read(launcherServiceProvider).callPhone(phone);
                      },
                      onOpenCard: () => context.push(
                        '${RouteNames.customerCardsPath}?id=${customer.customerId}',
                      ),
                      onQuickAdd: () => _openQuickEntrySheet(
                        customer: customer,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _SortFilterChip extends StatelessWidget {
  const _SortFilterChip({
    required this.label,
    required this.active,
    required this.descending,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool descending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.skyTint : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        side: BorderSide(
          color: active ? AppColors.primaryBlue : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 3,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? AppColors.primaryBlue : AppColors.slate,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                active
                    ? (descending
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded)
                    : Icons.swap_vert_rounded,
                size: 14,
                color: active ? AppColors.primaryBlue : AppColors.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleFilterChip extends StatelessWidget {
  const _ToggleFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryBlue : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        side: BorderSide(
          color: selected ? AppColors.primaryBlue : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 3,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: AppColors.surface,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.surface : AppColors.slate,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerDailyCard extends StatelessWidget {
  const _CustomerDailyCard({
    required this.customer,
    required this.sold,
    required this.empty,
    required this.balance,
    required this.paymentAmount,
    required this.isAdvance,
    required this.productLabel,
    required this.onCall,
    required this.onOpenCard,
    required this.onQuickAdd,
  });

  final CustomerItem customer;
  final int sold;
  final int empty;
  final int balance;
  final num paymentAmount;
  final bool isAdvance;
  final String productLabel;
  final VoidCallback onCall;
  final VoidCallback onOpenCard;
  final VoidCallback onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final payColor = paymentAmount <= 0
        ? AppColors.slate
        : (isAdvance ? AppColors.activeGreen : AppColors.danger);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenCard,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm + 4,
                AppSpacing.md,
                AppSpacing.sm + 4,
              ),
              child: Row(
                children: [
                  Material(
                    color: AppColors.skyTint,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onCall,
                      child: const SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          Icons.call_rounded,
                          color: AppColors.primaryBlue,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.controlNavy,
                                  ),
                        ),
                        if (productLabel.isNotEmpty)
                          Text(
                            productLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.mutedText,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Material(
                    color: AppColors.skyTint,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: AppColors.primaryBlue.withValues(alpha: 0.35),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onOpenCard,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.credit_card_rounded,
                              color: AppColors.primaryBlue,
                              size: 16,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Card',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Tooltip(
                    message: 'Add Entry',
                    child: Material(
                      color: AppColors.primaryBlue,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onQuickAdd,
                        child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.add_rounded,
                            color: AppColors.surface,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            IntrinsicHeight(
              child: Row(
                children: [
                  _MetricCell(
                    label: 'Sold',
                    value: '$sold',
                    valueColor: sold > 0
                        ? AppColors.primaryBlue
                        : AppColors.controlNavy,
                  ),
                  const VerticalDivider(width: 1, color: AppColors.border),
                  _MetricCell(
                    label: 'Empty',
                    value: '$empty',
                    valueColor: AppColors.controlNavy,
                  ),
                  const VerticalDivider(width: 1, color: AppColors.border),
                  _MetricCell(
                    label: 'Balance',
                    value: '$balance',
                    valueColor: balance > 0
                        ? AppColors.warning
                        : AppColors.controlNavy,
                  ),
                  const VerticalDivider(width: 1, color: AppColors.border),
                  _MetricCell(
                    label: isAdvance ? 'Adv.' : 'Pend. Pay.',
                    value: Formatters.currency(paymentAmount),
                    valueColor: payColor,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickEntrySheet extends ConsumerStatefulWidget {
  const _QuickEntrySheet({
    required this.customer,
    required this.initialDate,
    this.orderId,
    this.initialProductId,
    this.initialPurchaseQty,
  });

  final CustomerItem customer;
  final DateTime initialDate;
  final int? orderId;
  final int? initialProductId;
  final num? initialPurchaseQty;

  @override
  ConsumerState<_QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends ConsumerState<_QuickEntrySheet> {
  late final TextEditingController _soldController = TextEditingController(
    text: () {
      final qty = widget.initialPurchaseQty;
      if (qty == null || qty <= 0) return '1';
      return qty % 1 == 0 ? '${qty.toInt()}' : '$qty';
    }(),
  );
  final _emptyController = TextEditingController(text: '0');
  final _paymentController = TextEditingController();
  final _paymentNote = TextEditingController(text: 'Cash');
  String _paymentMode = 'cash';
  String? _recipient;
  bool _showPaymentFields = false;
  late final TextEditingController _balanceController = TextEditingController(
    text:
        '${widget.customer.balanceCan + (widget.initialPurchaseQty?.toInt() ?? 1)}',
  );

  PendingDelivery? _selectedOrder;
  bool _separate = false;
  bool _saving = false;
  int? get _orderId => widget.orderId ?? _selectedOrder?.id;

  void _choose(PendingDelivery? order, CardEntryPreview preview) {
    setState(() {
      if (order != null || _selectedOrder != null) {
        _soldController.text = (order?.qty ?? 1).toString();
      }
      _selectedOrder = order;
      _separate = order == null;
      _syncAutoBalance(preview);
    });
  }

  CustomerProductAssignment? _selectedProduct;
  late DateTime _selectedDate = widget.initialDate;
  bool _shareOnWhatsApp = true;
  bool _balanceEditedManually = false;
  int? _syncedProductId;
  int? _syncedPrevBalance;

  @override
  void dispose() {
    _soldController.dispose();
    _emptyController.dispose();
    _paymentController.dispose();
    _paymentNote.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  int get _soldQty => int.tryParse(_soldController.text.trim()) ?? 0;
  int get _emptyQty => int.tryParse(_emptyController.text.trim()) ?? 0;
  String get _isoDate => Formatters.isoDate(_selectedDate);

  void _syncAutoBalance(CardEntryPreview? preview) {
    if (_balanceEditedManually) return;
    final projected =
        preview?.projectedBalance(sold: _soldQty, empty: _emptyQty) ??
        (widget.customer.balanceCan + _soldQty - _emptyQty);
    _balanceController.text = '$projected';
  }

  void _stepSold(int delta, CardEntryPreview? preview) {
    if (delta > 0 && preview != null && _soldQty >= preview.currentStock) {
      McToast.showInfo(context, 'Insufficient stock. Only ${preview.currentStock} available.');
      return;
    }
    final next = (_soldQty + delta).clamp(0, 9999);
    setState(() {
      _soldController.text = '$next';
      _syncAutoBalance(preview);
    });
  }

  void _stepEmpty(int delta, CardEntryPreview? preview) {
    final next = (_emptyQty + delta).clamp(0, 9999);
    setState(() {
      _emptyController.text = '$next';
      _syncAutoBalance(preview);
    });
  }

  Future<void> _addStock(CardEntryPreview preview) async {
    String input = '';
    final quantity = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add stock: ${preview.productName}'),
        content: TextField(
          autofocus: true, onChanged: (value) => input = value, keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Additional available units'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            final n = int.tryParse(input);
            if (n != null && n > 0 && n <= 2147483647 - preview.currentStock) {
              Navigator.pop(ctx, n);
            } else {
              McToast.showError(ctx, 'Enter a valid positive quantity');
            }
          }, child: const Text('Add stock')),
        ],
      ),
    );
    if (!mounted || quantity == null) return;
    setState(() => _saving = true);
    final ok = await ref.read(productControllerProvider.notifier).addStock(
      productId: preview.productId, stock: quantity,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ref.invalidate(cardPreviewProvider);
    if (!ok) McToast.showError(context, extractErrorMessage(ref.read(productControllerProvider).error ?? 'Stock update failed'));
  }

  Future<void> _submit(
    CustomerProductAssignment? activeProduct,
    CardEntryPreview? preview,
  ) async {
    final customer = widget.customer;
    if (activeProduct == null) {
      McToast.showError(context, 'Please select a product');
      return;
    }

    final sold = num.tryParse(_soldController.text.trim()) ?? -1;
    final isReturnable = preview?.returnable ?? true;
    final empty = isReturnable
        ? (int.tryParse(_emptyController.text.trim()) ?? 0)
        : 0;
    if (sold < 0) {
      McToast.showError(context, 'Enter valid sold quantity');
      return;
    }

    final rawPay = _paymentController.text.trim();
    final paymentAmt = rawPay.isEmpty ? 0 : (num.tryParse(rawPay) ?? -1);
    if (!paymentAmt.isFinite ||
        paymentAmt < 0 ||
        (rawPay.isNotEmpty && paymentAmt > 0 && paymentAmt < 0.01)) {
      McToast.showError(context, 'Enter an amount of at least 0.01');
      return;
    }

    final recipient = ref.read(sessionProvider).role == AppUserRole.driver
        ? (_paymentMode == 'cash' ? 'driver' : _recipient)
        : null;
    if (paymentAmt > 0 && ref.read(sessionProvider).role == AppUserRole.driver && recipient == null) {
      McToast.showError(context, 'Choose who received the payment.');
      return;
    }

    if (_saving) return;
    if (preview == null || !sold.isFinite || sold != sold.truncate()) {
      McToast.showError(context, 'Check the price and enter a whole quantity.');
      return;
    }
    final order = preview.pendingOrders.where((o) => o.id == _orderId).firstOrNull;
    final changed = order != null && ((order.quotedGst ?? 0) != preview.gstPercent ||
        (order.quotedRate != null && order.quotedRate != preview.rate));
    if (changed) {
      final confirm = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
        title: const Text('Order price changed'),
        content: Text('The new total is ${Formatters.currency(preview.totalFor(sold))}. Confirm the amount with the customer before saving.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Go back')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Customer agreed')),
        ],
      ));
      if (!mounted || confirm != true) return;
    }
    if (_orderId != null && preview.existingQuantities.contains(sold)) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Similar delivery found'),
          content: Text('A delivery of $sold x ${activeProduct.productName} for ${customer.name} was already recorded on ${Formatters.displayDate(_selectedDate)}. Only continue if this was another delivery.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Go back')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add another entry')),
          ],
        ),
      );
      if (!mounted || proceed != true || _saving) return;
    }
    setState(() => _saving = true);
    final saved = await ref
        .read(cardControllerProvider.notifier)
        .createCardEntry(
          payment: paymentAmt > 0 ? {
            'amount': paymentAmt,
            'paymentMode': _paymentMode,
            'recipient': ?recipient,
            'paymentText': _paymentNote.text.trim(),
          } : null,
          expectedGst: preview.gstPercent,
          expectedRate: preview.rate,
          priceConfirmed: changed,
          orderId: _orderId,
          customerId: customer.customerId,
          productId: activeProduct.productId,
          purchaseCan: sold,
          emptyCan: empty,
          date: _isoDate,
        );

    if (!mounted) return;
    final state = ref.read(cardControllerProvider);
    if (state.hasError || saved == null) {
      setState(() => _saving = false);
      ref.invalidate(cardPreviewProvider);
      final err = state.error ?? 'Failed to save entry';
      if (err is SavePending) {
        if (err.submitted) Navigator.of(context).pop();
        return;
      }
      if (showJarConflict(context, ref, err)) return;
      await McToast.showPlanAwareError(
        context,
        error: err,
        message: extractErrorMessage(err),
      );
      return;
    }

    final pending = paymentAmt > 0 && recipient == 'vendor';
    if (pending) McToast.showSuccess(context, 'Delivery saved. Payment awaits vendor verification.');
    final receipt = pending
        ? '\nAwaiting vendor verification: ${Formatters.currency(paymentAmt)}'
        : paymentAmt > 0
        ? '\nPaid: ${Formatters.currency(paymentAmt)}\nMode: ${_paymentMode.toUpperCase()}'
        : '';

    final contact = customer.contact ?? '';
    if (_shareOnWhatsApp && contact.isNotEmpty) {
      final msg =
          'Hello ${customer.name},\nDelivery update (${Formatters.displayDate(_selectedDate)}):\n'
          'Product: ${activeProduct.productName}\n'
          'Sold: ${saved.purchaseCan.toStringAsFixed(saved.purchaseCan % 1 == 0 ? 0 : 1)}\n'
          '${saved.returnable ? 'Empty Returned: ${saved.emptyCan}\nBottle Balance: ${saved.balanceCan}\n' : ''}'
          'Amount: ${Formatters.currency(saved.amount)}'
          '$receipt\n'
          '- Monthly Cards';
      try {
        await ref.read(launcherServiceProvider).openWhatsApp(
          phoneDigits: contact,
          message: msg,
        );
      } catch (_) {
        // Sharing is optional. Never leave a saved delivery open for resubmission.
        if (mounted) McToast.showError(context, 'Could not open WhatsApp');
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final isSubmitting =
        ref.watch(cardControllerProvider).isLoading;
    final customer = widget.customer;

    final productsAsync = ref.watch(
      customerProductsProvider(customer.customerId),
    );
    final customerProducts =
        productsAsync.value ?? const <CustomerProductAssignment>[];

    CustomerProductAssignment? activeProduct;
    if (customerProducts.isNotEmpty) {
      final targetProductId =
          _selectedProduct?.productId ?? widget.initialProductId;
      final idx = targetProductId == null
          ? -1
          : customerProducts.indexWhere((p) => p.productId == targetProductId);
      activeProduct = widget.orderId != null && idx < 0
          ? null
          : idx >= 0
          ? customerProducts[idx]
          : customerProducts.firstWhere(
              (p) => p.defaultProduct,
              orElse: () => customerProducts.first,
            );
    }

    final previewAsync = activeProduct != null
        ? ref.watch(
            cardPreviewProvider(
              CardPreviewQuery(
                customerId: customer.customerId,
                productId: activeProduct.productId,
                date: _isoDate,
              ),
            ),
          )
        : null;
    final preview = previewAsync?.value;
    final locked = _orderId != null;
    final ready =
        preview != null &&
        previewAsync?.isLoading == false &&
        previewAsync?.hasError == false &&
        !productsAsync.isLoading &&
        !productsAsync.hasError;
    final orders = preview?.pendingOrders ?? const <PendingDelivery>[];
    final matches = orders.any((o) => o.id == _orderId && o.qty == _soldQty);
    final shortage = preview != null && _soldQty > preview.currentStock;
    final canSave =
        ready && !shortage &&
        (locked
            ? matches
            : _separate || (orders.isEmpty && preview.pendingOrderQty == 0));
    final isReturnable = preview?.returnable ?? true;

    if (preview != null &&
        !_balanceEditedManually &&
        (_syncedProductId != preview.productId ||
            _syncedPrevBalance != preview.previousBottleBalance)) {
      _syncedProductId = preview.productId;
      _syncedPrevBalance = preview.previousBottleBalance;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_balanceEditedManually) {
          setState(() => _syncAutoBalance(preview));
        }
      });
    }

    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(
        absorbing: _saving,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  McSheetHeader(
                    title: 'Add Delivery Entry',
                    subtitle: [
                      customer.name,
                      if (customer.contact != null &&
                          customer.contact!.isNotEmpty)
                        customer.contact!,
                    ].join(' • '),
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.skyTint,
                      child: Text(
                        Formatters.initials(customer.name),
                        style: const TextStyle(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    trailing: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        context.push(
                          '${RouteNames.customerCardsPath}?id=${customer.customerId}',
                        );
                      },
                      icon: const Icon(Icons.credit_card_rounded, size: 15),
                      label: const Text('Card'),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: AppColors.primaryBlue,
                        backgroundColor: AppColors.skyTint,
                        side: BorderSide(
                          color: AppColors.primaryBlue.withValues(alpha: 0.35),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                    ),
                  ),
                  if (locked)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.lock_outline),
                      title: Text(
                        'Order #$_orderId  |  ${Formatters.displayDate(_selectedDate)}',
                      ),
                      subtitle: Text(
                        activeProduct?.productName ??
                            'Ordered product unavailable',
                      ),
                    )
                  else ...[
                    McDateField(
                      label: l10n.tr('date', defaultValue: 'Date'),
                      selectedDate: _selectedDate,
                      onDateSelected: (d) => setState(() {
                        _selectedDate = d;
                        _separate = false;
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
                            (p) => DropdownMenuItem<CustomerProductAssignment>(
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
                        _separate = false;
                        _balanceEditedManually = false;
                      }),
                    ),
                  ],
                  if (productsAsync.hasError || previewAsync?.hasError == true)
                    TextButton(
                      onPressed: () {
                        ref.invalidate(
                          customerProductsProvider(customer.customerId),
                        );
                        ref.invalidate(cardPreviewProvider);
                      },
                      child: const Text(
                        'Could not load delivery details. Retry',
                      ),
                    )
                  else if (productsAsync.isLoading ||
                      previewAsync?.isLoading == true)
                    const LinearProgressIndicator()
                  else if (activeProduct == null)
                    const Text(
                      'Check the assigned products before recording a delivery.',
                    )
                  else if (locked && !matches)
                    const Text(
                      'Order unavailable or changed. Close and refresh your orders.',
                    )
                  else if (orders.isEmpty &&
                      (preview?.pendingOrderQty ?? 0) > 0)
                    const Text(
                      'Pending order details unavailable. Refresh before saving.',
                    ),
                  if (preview != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _InfoTag(
                          icon: Icons.currency_rupee_rounded,
                          label: 'Rate ${Formatters.currency(preview.rate)}',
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
                        if (isReturnable)
                          _InfoTag(
                            icon: Icons.history_rounded,
                            label: 'Prev Bal: ${preview.previousBottleBalance}',
                            color: AppColors.slate,
                            bgColor: AppColors.background,
                          ),
                      ],
                    ),
                    if (widget.orderId == null && orders.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.skyTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pending orders',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            for (final order in orders)
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '#${order.id}  -  Qty ${order.qty}  ${order.time}',
                                    ),
                                  ),
                                  ChoiceChip(
                                    label: Text(
                                      _orderId == order.id
                                          ? 'Selected'
                                          : 'Use Order',
                                    ),
                                    selected: _orderId == order.id,
                                    onSelected: (_) => _choose(order, preview),
                                  ),
                                ],
                              ),
                            ChoiceChip(
                              label: const Text('Separate Entry'),
                              selected: _separate,
                              onSelected: (_) => _choose(null, preview),
                            ),
                            Text(
                              _separate
                                  ? 'All orders will stay pending.'
                                  : locked
                                  ? 'Only the selected order will close.'
                                  : 'Choose an order or a separate entry to continue.',
                            ),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (shortage || preview?.currentStock == 0) ...[
                    Text(shortage
                        ? 'Insufficient stock. ${preview.currentStock} available, ${_soldQty - preview.currentStock} more needed.'
                        : 'Out of stock. Empty returns are still available.',
                      style: const TextStyle(color: AppColors.danger)),
                    if (ref.watch(sessionProvider).role == AppUserRole.vendor)
                      TextButton.icon(onPressed: () => _addStock(preview!),
                        icon: const Icon(Icons.add), label: const Text('Add stock'))
                    else
                      const Text('Contact your vendor to replenish stock.'),
                  ],
                  if (locked)
                    Text(
                      'Sold: $_soldQty (ordered quantity)',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    )
                  else
                    _StepperRow(
                      icon: Icons.local_drink_outlined,
                      label: l10n.tr('sold', defaultValue: 'Sold'),
                      controller: _soldController,
                      onMinus: () => _stepSold(-1, preview),
                      onPlus: () => _stepSold(1, preview),
                      onChanged: (_) =>
                          setState(() => _syncAutoBalance(preview)),
                    ),
                  if (preview != null && preview.gstPercent > 0 && _soldQty > 0)
                    Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Subtotal  ${Formatters.currency(_soldQty * preview.rate)}'),
                        Text('CGST ${preview.gstPercent / 2}%  ${Formatters.currency(preview.taxFor(_soldQty) / 2)}'),
                        Text('SGST ${preview.gstPercent / 2}%  ${Formatters.currency(preview.taxFor(_soldQty) / 2)}'),
                        Text('Total including GST  ${Formatters.currency(preview.totalFor(_soldQty))}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                        const Text('Enter only the payment actually received.'),
                      ],
                    ))),
                  if (isReturnable) ...[
                    const SizedBox(height: AppSpacing.md),
                    _StepperRow(
                      icon: Icons.recycling_rounded,
                      label: l10n.tr('empty', defaultValue: 'Empty'),
                      controller: _emptyController,
                      onMinus: () => _stepEmpty(-1, preview),
                      onPlus: () => _stepEmpty(1, preview),
                      onChanged: (_) =>
                          setState(() => _syncAutoBalance(preview)),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm + 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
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
                          Text(
                            _balanceController.text,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.controlNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  McTextField(
                    controller: _paymentController,
                    onChanged: (value) {
                      final amount = num.tryParse(value.trim()) ?? 0;
                      final show = amount.isFinite && amount > 0;
                      if (show != _showPaymentFields) {
                        setState(() => _showPaymentFields = show);
                      }
                    },
                    hintText: l10n.tr(
                      'payment_received_optional',
                      defaultValue: 'Payment Received (Optional)',
                    ),
                    prefixIcon: Icons.currency_rupee_rounded,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  if (_showPaymentFields) ...[
                    const SizedBox(height: AppSpacing.md),
                    PaymentMethodFields(
                      mode: _paymentMode,
                      noteController: _paymentNote,
                      recipient: _recipient,
                      onRecipient: ref.watch(sessionProvider).role == AppUserRole.driver
                          ? (value) => setState(() => _recipient = value)
                          : null,
                      onChanged: (mode) => setState(() {
                        if (_paymentMode != mode) _recipient = null;
                        _paymentMode = mode;
                      }),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  InkWell(
                    onTap: () =>
                        setState(() => _shareOnWhatsApp = !_shareOnWhatsApp),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Checkbox(
                          value: _shareOnWhatsApp,
                          onChanged: (val) =>
                              setState(() => _shareOnWhatsApp = val ?? true),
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
                          label: locked
                              ? 'Save & Complete'
                              : l10n.tr('submit', defaultValue: 'Submit'),
                          isLoading: _saving || isSubmitting,
                          onPressed: canSave
                              ? () => _submit(activeProduct, preview)
                              : null,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: McSecondaryButton(
                          label: l10n.tr('cancel', defaultValue: 'Cancel'),
                          onPressed: () => Navigator.of(context).pop(false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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
