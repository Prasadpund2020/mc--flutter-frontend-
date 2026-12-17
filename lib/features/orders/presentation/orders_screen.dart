import '../../cards/data/repositories/card_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/launcher_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../cards/presentation/daily_entries_screen.dart';
import '../../customers/data/models/customer_models.dart';
import '../../customers/providers/customer_providers.dart';
import '../../products/data/models/product_models.dart';
import '../../products/providers/product_providers.dart';
import '../data/models/order_models.dart';
import '../data/repositories/order_repository.dart';
import '../providers/order_providers.dart';

/// Upcoming & Past Orders screen replacing `myorders.html` & `past_order.html`.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key, this.initialMode = 'upcoming'});

  final String initialMode; // 'upcoming' | 'past' | 'all'

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  final _searchController = TextEditingController();
  late int _modeIndex;
  String? _statusFilter;
  final List<OrderItem> _extraOrders = [];
  int _loadedPage = 1;
  bool _loadingMore = false;
  OrderFilter? _lastFilter;

  int _pageGeneration = 0;

  void _resetPagination() {
    _pageGeneration++;
    _extraOrders.clear();
    _loadedPage = 1;
    _loadingMore = false;
  }

  Future<void> _loadMore(OrderFilter filter, int totalCount) async {
    if (_loadingMore) return;
    final generation = _pageGeneration;
    setState(() => _loadingMore = true);
    try {
      final nextPage = _loadedPage + 1;
      final res = await ref.read(orderRepositoryProvider).listOrders(
            mode: filter.mode,
            status: filter.status,
            page: nextPage,
            limit: 50,
          );
      if (!mounted || generation != _pageGeneration) return;
      final existingIds = _extraOrders.map((o) => o.id).toSet();
      setState(() {
        _extraOrders.addAll(
          res.items.where((o) => !existingIds.contains(o.id)),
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
  void initState() {
    super.initState();
    _modeIndex = switch (widget.initialMode) {
      'past' => 1,
      'all' => 2,
      _ => 0,
    };
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _modeParam => switch (_modeIndex) {
        1 => 'past',
        2 => 'all',
        _ => 'upcoming',
      };

  Future<void> _openOrderForm({OrderItem? existing}) async {
    await OrderFormSheet.show(context, existing: existing);
  }

  Future<void> _postponeOrder(OrderItem item) async {
    DateTime picked = item.isOverdue ? DateTime.now() : DateTime.tryParse(item.date) ??
        DateTime.now().add(const Duration(days: 1));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(item.isOverdue ? 'Reschedule Order' : 'Postpone Order'),
          content: McDateField(
            label: 'New Delivery Date',
            selectedDate: picked,
            onDateSelected: (d) => setDialogState(() => picked = d),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(item.isOverdue ? 'Reschedule' : 'Postpone'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    final updated = await ref
        .read(orderControllerProvider.notifier)
        .updateOrder(
          item.id,
          action: 'postpone',
          date: Formatters.isoDate(picked),
        );
    if (!mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, item.isOverdue ? 'Order rescheduled' : 'Order postponed');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(orderControllerProvider).error ?? 'Order action failed',
        ),
      );
    }
  }

  Future<void> _addEntryFromOrder(OrderItem item) async {
    final activeCustomers =
        ref.read(allActiveCustomersProvider).value ?? const <CustomerItem>[];
    final customer = activeCustomers.firstWhere(
      (c) => c.customerId == item.customerId,
      orElse: () => CustomerItem(
        customerId: item.customerId,
        vendorId: item.vendorId,
        name: item.customerName.isNotEmpty
            ? item.customerName
            : 'Customer #${item.customerId}',
        contact: item.customerContact,
        address: item.address,
      ),
    );
    final orderDate = DateTime.tryParse(item.date);
    if (orderDate == null || item.productId <= 0 || item.qty <= 0) {
      McToast.showError(context, 'Check the order date, product and quantity.');
      return;
    }

    final saved = await showQuickEntrySheet(
      context,
      customer: customer,
      initialDate: orderDate,
      orderId: item.id,
      initialProductId: item.productId,
      initialPurchaseQty: item.qty > 0 ? item.qty : null,
    );

    if (saved == true && mounted) {
      McToast.showSuccess(context, 'Delivery entry saved & order completed');
    }
  }

  Future<void> _remindOrder(OrderItem item) async {
    final updated =
        await ref.read(orderControllerProvider.notifier).remindOrder(item.id);
    if (!mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, 'Reminder sent to vendor');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(orderControllerProvider).error ?? 'Order action failed',
        ),
      );
    }
  }

  Future<void> _cancelOrder(OrderItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.isOverdue ? 'Close Order' : 'Cancel Order'),
        content: Text(item.isOverdue
            ? 'Close order #${item.id}? It will stay in history. No delivery, stock change or payment will be recorded. This cannot be undone.'
            : 'Do you want to cancel order #${item.id}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(item.isOverdue ? 'Close Order' : 'Cancel Order'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref
        .read(orderControllerProvider.notifier)
        .cancelOrDeleteOrder(item.id);
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, item.isOverdue ? 'Order closed' : 'Order cancelled');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(orderControllerProvider).error ?? 'Order action failed',
        ),
      );
    }
  }

  void _showOrderDetail(OrderItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Order #${item.id}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  _OrderStatusBadge(status: item.status),
                ],
              ),
              if (item.isExpired)
                const Text('No delivery was confirmed within 3 days. This order is read-only.'),
              if (item.isOverdue)
                const Text('Record the original delivery or reschedule. This order expires after 3 full days.'),
              const SizedBox(height: AppSpacing.md),
              _DetailLine(
                label: 'Added By',
                value: item.placedByName.isNotEmpty
                    ? '${item.placedByName} (${item.placedBy})'
                    : item.placedBy,
              ),
              _DetailLine(label: 'Product', value: item.productName),
              if (item.customerName.isNotEmpty)
                _DetailLine(label: 'Customer', value: item.customerName),
              if (item.customerContact.isNotEmpty)
                InkWell(
                  onTap: () => ref
                      .read(launcherServiceProvider)
                      .callPhone(item.customerContact),
                  child: _DetailLine(
                    label: 'Contact',
                    value: '${Formatters.indianPhone(item.customerContact)} (Tap to Call)',
                    valueColor: AppColors.primaryBlue,
                  ),
                ),
              _DetailLine(label: 'Date', value: item.date),
              if (item.deliveryTime.isNotEmpty)
                _DetailLine(label: 'Delivery Time', value: item.deliveryTime),
              if (item.orderType.isNotEmpty)
                _DetailLine(label: 'Order Type', value: item.orderType),
              _DetailLine(label: 'Jar Qty', value: '${item.qty.toInt()}'),
              if (item.address.isNotEmpty)
                _DetailLine(label: 'Address', value: item.address),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (item.permissions.canComplete) ...[
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _addEntryFromOrder(item);
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                      label: const Text('Add Entry'),
                    ),
                  ],
                  if (item.permissions.canPostpone)
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _postponeOrder(item);
                      },
                      icon: const Icon(Icons.schedule_rounded, size: 18),
                      label: Text(item.isOverdue ? 'Reschedule' : 'Postpone'),
                    ),
                  if (item.permissions.canEdit)
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openOrderForm(existing: item);
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                  if (item.permissions.canRemind)
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _remindOrder(item);
                      },
                      icon: const Icon(Icons.notifications_active_outlined, size: 18),
                      label: const Text('Remind'),
                    ),
                  if (item.permissions.canCancel)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _cancelOrder(item);
                      },
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: Text(item.isOverdue ? 'Close Order' : 'Cancel Order'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = OrderFilter(mode: _modeParam, status: _statusFilter);
    if (_lastFilter != filter) {
      _lastFilter = filter;
      _resetPagination();
    }
    // Later pages belong to this specific first-page result.
    ref.listen(ordersListProvider(filter), (previous, next) {
      if (next.isLoading) _resetPagination();
    });
    final ordersAsync = ref.watch(ordersListProvider(filter));
    final overdueCount = ordersAsync.value?.overdueCount ?? 0;

    final query = _searchController.text.trim().toLowerCase();

    return McScaffold(
      title: 'Orders',
      enableDrawer: true,
      actions: [
        IconButton(
          tooltip: 'Add Order',
          icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.surface),
          onPressed: () => _openOrderForm(),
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
                McSegmentedTabs(
                  tabs: const ['Upcoming', 'Past', 'All'],
                  selectedIndex: _modeIndex,
                  onChanged: (idx) => setState(() {
                    _modeIndex = idx;
                    _statusFilter = null;
                  }),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_modeIndex == 0 && overdueCount > 0)
                  TextButton.icon(
                    icon: const Icon(Icons.schedule, color: AppColors.danger),
                    label: Text('Review overdue orders ($overdueCount)'),
                    onPressed: () => setState(() {
                      _modeIndex = 1;
                      _statusFilter = 'overdue';
                      _searchController.clear();
                    }),
                  ),
                if (_modeIndex != 0)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final option in <String?, String>{
                        null: 'All Status',
                        if (_modeIndex == 2) 'pending': 'Pending',
                        'overdue': 'Overdue ($overdueCount)',
                        'expired': 'Expired',
                        'completed': 'Completed',
                        'closed': 'Closed',
                        'reversed': 'Delivery reversed',
                        'delete': 'Cancelled',
                      }.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: _FilterChip(
                            label: option.value,
                            selected: _statusFilter == option.key,
                            onTap: () => setState(() => _statusFilter = option.key),
                          ),
                        ),
                    ]),
                  ),
                const SizedBox(height: AppSpacing.sm),
                McTextField(
                  hintText: 'Search by date, customer or product...',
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
                setState(_resetPagination);
                ref.invalidate(ordersListProvider);
              },
              child: ordersAsync.when(
                loading: () =>
                    const McLoadingShimmer(itemCount: 4, itemHeight: 112),
                error: (err, _) => McErrorView(
                  message: extractErrorMessage(err),
                  onRetry: () {
                    setState(_resetPagination);
                    ref.invalidate(ordersListProvider);
                  },
                ),
                data: (res) {
                  final page1Ids = res.items.map((o) => o.id).toSet();
                  final allRaw = [
                    ...res.items,
                    ..._extraOrders.where((o) => !page1Ids.contains(o.id)),
                  ];
                  final hasMore = allRaw.length < res.total;
                  final items = allRaw.where((o) {
                    if (query.isEmpty) return true;
                    return o.customerName.toLowerCase().contains(query) ||
                        o.productName.toLowerCase().contains(query) ||
                        o.date.toLowerCase().contains(query) ||
                        o.address.toLowerCase().contains(query);
                  }).toList();

                  if (items.isEmpty && !hasMore) {
                    return McEmptyState(
                      title: 'No orders found',
                      subtitle: 'Tap + in the top bar to place a new jar order.',
                      icon: Icons.receipt_long_outlined,
                      actionLabel: 'Add Order',
                      onAction: () => _openOrderForm(),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    itemCount: items.length + (hasMore ? 1 : 0),
                    itemBuilder: (context, idx) {
                      if (idx >= items.length) {
                        return McLoadMoreFooter(
                          loadedCount: allRaw.length,
                          totalCount: res.total,
                          isLoading: _loadingMore,
                          onLoadMore: () => _loadMore(filter, res.total),
                        );
                      }
                      final item = items[idx];
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: InkWell(
                          onTap: () => _showOrderDetail(item),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusLg),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.customerName.isNotEmpty
                                            ? item.customerName
                                            : item.productName,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.controlNavy,
                                        ),
                                      ),
                                    ),
                                    _OrderStatusBadge(status: item.status),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${item.productName} • Qty: ${item.qty.toInt()} • ${item.date}'
                                  '${item.deliveryTime.isNotEmpty ? ' (${item.deliveryTime})' : ''}',
                                  style: const TextStyle(
                                    color: AppColors.slate,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (item.placedByName.isNotEmpty ||
                                    item.orderType.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Added by: ${item.placedByName.isNotEmpty ? item.placedByName : item.placedBy}'
                                    '${item.orderType.isNotEmpty ? ' • ${item.orderType}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.mutedText,
                                    ),
                                  ),
                                ],
                                if (item.permissions.canComplete ||
                                    item.permissions.canPostpone ||
                                    item.permissions.canRemind ||
                                    item.permissions.canCancel) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Wrap(
                                    spacing: AppSpacing.xs,
                                    children: [
                                      if (item.permissions.canComplete) ...[
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.add_circle_outline_rounded,
                                            size: 16,
                                            color: AppColors.primaryBlue,
                                          ),
                                          label: const Text('Add Entry'),
                                          onPressed: () =>
                                              _addEntryFromOrder(item),
                                        ),
                                      ],
                                      if (item.permissions.canPostpone)
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.schedule_rounded,
                                            size: 16,
                                            color: AppColors.primaryBlue,
                                          ),
                                          label: Text(item.isOverdue ? 'Reschedule' : 'Postpone'),
                                          onPressed: () => _postponeOrder(item),
                                        ),
                                      if (item.isOverdue && item.permissions.canCancel)
                                        ActionChip(
                                          label: const Text('Close'),
                                          onPressed: () => _cancelOrder(item),
                                        ),
                                      if (item.permissions.canRemind)
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.notifications_active_outlined,
                                            size: 16,
                                            color: AppColors.warning,
                                          ),
                                          label: const Text('Remind'),
                                          onPressed: () => _remindOrder(item),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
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

class OrderFormSheet extends ConsumerStatefulWidget {
  const OrderFormSheet({super.key, this.existing});

  final OrderItem? existing;

  static Future<void> show(BuildContext context, {OrderItem? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => OrderFormSheet(existing: existing),
    );
  }

  @override
  ConsumerState<OrderFormSheet> createState() => _OrderFormSheetState();
}

class _OrderFormSheetState extends ConsumerState<OrderFormSheet> {
  final _qtyController = TextEditingController(text: '1');
  final _addressController = TextEditingController();
  final _deliveryTimeController = TextEditingController();

  CustomerItem? _selectedCustomer;
  int? _selectedProductId;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay? _selectedTime;
  String _orderType = 'Regular';
  String? _formError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _qtyController.text = '${e.qty.toInt()}';
      _addressController.text = e.address;
      _deliveryTimeController.text = e.deliveryTime;
      final parts = e.deliveryTime.split(':');
      if (parts.length >= 2) {
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h != null && m != null && h >= 0 && h < 24 && m >= 0 && m < 60) {
          _selectedTime = TimeOfDay(hour: h, minute: m);
        }
      }
      _selectedProductId = e.productId;
      _selectedDate = DateTime.tryParse(e.date) ?? DateTime.now();
      if (e.orderType.isNotEmpty) {
        _orderType = e.orderType;
      }
    }
  }

  Future<void> _pickDeliveryTime() async {
    final initial = _selectedTime ?? TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    setState(() {
      _selectedTime = picked;
      _deliveryTimeController.text = '$hh:$mm';
      _formError = null;
    });
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _addressController.dispose();
    _deliveryTimeController.dispose();
    super.dispose();
  }

  bool _checking = false;
  Future<void> _submit() async {
    if (_checking) return;
    _checking = true;
    try {
      await _reviewAndSave();
    } finally {
      _checking = false;
    }
  }

  Future<void> _reviewAndSave() async {
    setState(() => _formError = null);

    final role = ref.read(sessionProvider).role;
    final needsCustomer = role != AppUserRole.customer && widget.existing == null;
    if (needsCustomer && _selectedCustomer == null) {
      setState(() => _formError = 'Please select a customer');
      return;
    }
    if (_selectedProductId == null) {
      setState(() => _formError = 'Please select a product');
      return;
    }
    final qty = num.tryParse(_qtyController.text.trim()) ?? 0;
    if (qty <= 0) {
      setState(() => _formError = 'Enter valid jar quantity');
      return;
    }
    final deliveryTime = _deliveryTimeController.text.trim();
    if (deliveryTime.isEmpty ||
        !RegExp(r'^\d{2}:\d{2}(:\d{2})?$').hasMatch(deliveryTime)) {
      setState(() => _formError = 'Please select delivery time');
      return;
    }
    final address = _addressController.text.trim();
    if (address.isEmpty) {
      setState(() => _formError = 'Please enter delivery address');
      return;
    }

    final user = ref.read(sessionProvider).user;
    final customerId = widget.existing?.customerId ?? (role == AppUserRole.customer
        ? user?.customerId ?? int.tryParse(user?.id ?? '')
        : _selectedCustomer?.customerId);
    if (customerId == null || !qty.isFinite || qty != qty.truncate()) {
      setState(() => _formError = 'Check the customer and enter a whole quantity.');
      return;
    }
    final date = Formatters.isoDate(_selectedDate);
    final productId = _selectedProductId!;
    final repo = ref.read(cardRepositoryProvider);
    final preview = await AsyncValue.guard(() => repo.getPreview(
      customerId: customerId, productId: productId, date: date));
    if (!mounted) return;
    if (preview.hasError) {
      setState(() => _formError = extractErrorMessage(preview.error!));
      return;
    }
    final price = preview.requireValue;
    if (price.gstPercent > 0) {
      final confirmed = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
        title: const Text('Confirm order price'),
        content: Text('${price.productName} x $qty\nGST ${price.gstPercent}%   ${Formatters.currency(price.taxFor(qty))}\nTotal including GST   ${Formatters.currency(price.totalFor(qty))}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Go back')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Confirm order')),
        ],
      ));
      if (!mounted || confirmed != true) return;
    }
    if (productId != _selectedProductId || date != Formatters.isoDate(_selectedDate) ||
        (widget.existing == null && role != AppUserRole.customer && customerId != _selectedCustomer?.customerId)) {
      setState(() => _formError = 'Order changed. Review and try again.');
      return;
    }
    final controller = ref.read(orderControllerProvider.notifier);
    OrderItem? result;
    if (widget.existing != null) {
      result = await controller.updateOrder(
        widget.existing!.id,
        action: 'edit',
        productId: _selectedProductId,
        date: Formatters.isoDate(_selectedDate),
        expectedGst: price.gstPercent,
        expectedRate: price.rate,
        qty: qty,
        address: address,
        deliveryTime: deliveryTime,
        orderType: _orderType,
      );
    } else {
      result = await controller.createOrder(
        customerId: _selectedCustomer?.customerId,
        productId: _selectedProductId!,
        date: Formatters.isoDate(_selectedDate),
        expectedGst: price.gstPercent,
        expectedRate: price.rate,
        qty: qty,
        address: address,
        deliveryTime: deliveryTime,
        orderType: _orderType,
      );
    }

    if (!mounted) return;
    if (result != null) {
      McToast.showSuccess(
        context,
        widget.existing != null ? 'Order updated' : 'Order placed',
      );
      Navigator.pop(context);
    } else {
      setState(() {
        _formError = extractErrorMessage(
          ref.read(orderControllerProvider).error ?? 'Order action failed',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).role;
    final customers =
        ref.watch(allActiveCustomersProvider).value ?? const <CustomerItem>[];
    final products = role == AppUserRole.customer
        ? const <VendorProduct>[]
        : (ref.watch(productsListProvider).value?.active ??
            const <VendorProduct>[]);

    final custIdForProducts = role == AppUserRole.customer
        ? (ref.watch(sessionProvider).user?.customerId ??
            int.tryParse(ref.watch(sessionProvider).user?.id ?? '') ??
            0)
        : 0;
    final custProducts = custIdForProducts > 0
        ? (ref.watch(customerProductsProvider(custIdForProducts)).value ??
            const <CustomerProductAssignment>[])
        : const <CustomerProductAssignment>[];

    if (role == AppUserRole.customer &&
        _selectedProductId == null &&
        custProducts.isNotEmpty) {
      final preferred = custProducts.firstWhere(
        (p) => p.defaultProduct,
        orElse: () => custProducts.first,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedProductId == null) {
          setState(() => _selectedProductId = preferred.productId);
        }
      });
    }

    final isSaving = ref.watch(orderControllerProvider).isLoading;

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
              title: widget.existing != null ? 'Edit Order' : 'Add New Order',
              subtitle: 'Schedule jar or bottle delivery',
              icon: Icons.shopping_bag_outlined,
            ),
            if (role != AppUserRole.customer && widget.existing == null) ...[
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
                onChanged: (c) {
                  setState(() {
                    _selectedCustomer = c;
                    if (c != null && _addressController.text.isEmpty) {
                      _addressController.text = c.address;
                    }
                  });
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (role == AppUserRole.customer)
              McDropdownField<int>(
                hintText: 'Select Product',
                prefixIcon: Icons.inventory_2_outlined,
                value: _selectedProductId,
                items: custProducts
                    .map(
                      (p) => DropdownMenuItem<int>(
                        value: p.productId,
                        child: Text(p.productName),
                      ),
                    )
                    .toList(),
                onChanged: (id) => setState(() => _selectedProductId = id),
              )
            else
              McDropdownField<int>(
                hintText: 'Select Product',
                prefixIcon: Icons.inventory_2_outlined,
                value: _selectedProductId,
                items: products
                    .map(
                      (p) => DropdownMenuItem<int>(
                        value: p.id,
                        child: Text(p.name),
                      ),
                    )
                    .toList(),
                onChanged: (id) => setState(() => _selectedProductId = id),
              ),
            const SizedBox(height: AppSpacing.md),
            McDateField(
              label: 'Order Date',
              selectedDate: _selectedDate,
              onDateSelected: (d) => setState(() => _selectedDate = d),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: McTextField(
                    labelText: 'Jar Qty',
                    hintText: 'Qty',
                    prefixIcon: Icons.local_drink_outlined,
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: McDropdownField<String>(
                    hintText: 'Order Type',
                    prefixIcon: Icons.category_outlined,
                    value: _orderType,
                    items: const [
                      DropdownMenuItem(value: 'Regular', child: Text('Regular')),
                      DropdownMenuItem(value: 'Event', child: Text('Event')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _orderType = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Delivery Time',
              hintText: 'Tap to select time (HH:MM)',
              prefixIcon: Icons.access_time_rounded,
              controller: _deliveryTimeController,
              readOnly: true,
              onTap: _pickDeliveryTime,
            ),
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Delivery Address',
              hintText: 'Enter delivery address / place',
              prefixIcon: Icons.location_on_outlined,
              controller: _addressController,
              maxLines: 2,
            ),
            if (_formError != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  _formError!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            McPrimaryButton(
              label: widget.existing != null ? 'Update Order' : 'Place Order',
              isLoading: isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderStatusBadge extends StatelessWidget {
  const _OrderStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (status) {
      'overdue' => ('Overdue', AppColors.danger, AppColors.dangerBg),
      'expired' => ('Expired', AppColors.mutedText, AppColors.background),
      'reversed' => ('Delivery reversed', AppColors.danger, AppColors.dangerBg),
      'closed' => ('Closed', AppColors.primaryBlue, AppColors.background),
      'completed' => ('Completed', AppColors.activeGreen, AppColors.activeGreenBg),
      'delete' => ('Cancelled', AppColors.danger, AppColors.dangerBg),
      _ => ('Pending', AppColors.warning, AppColors.warningBg),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.label,
    required this.value,
    this.valueColor = AppColors.controlNavy,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.slate,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
