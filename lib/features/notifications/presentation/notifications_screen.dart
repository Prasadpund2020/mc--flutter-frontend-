import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../customers/data/models/customer_models.dart';
import '../../customers/providers/customer_providers.dart';
import '../data/models/notification_models.dart';
import '../data/repositories/notification_repository.dart';
import '../providers/notification_providers.dart';

/// Notifications Inbox, Compose, Cleanup & Messaging Diagnostics screen replacing `notification.html`.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _searchController = TextEditingController();
  String? _typeFilter;
  final List<NotificationItem> _extraNotifications = [];
  int _loadedPage = 1;
  bool _loadingMore = false;
  String? _lastTypeFilter;

  int _pageGeneration = 0;

  void _resetPagination() {
    _pageGeneration++;
    _extraNotifications.clear();
    _loadedPage = 1;
    _loadingMore = false;
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    final generation = _pageGeneration;
    setState(() => _loadingMore = true);
    try {
      final nextPage = _loadedPage + 1;
      final res =
          await ref.read(notificationRepositoryProvider).listNotifications(
                type: _typeFilter,
                page: nextPage,
                limit: 50,
              );
      if (!mounted || generation != _pageGeneration) return;
      final existingIds = _extraNotifications.map((n) => n.id).toSet();
      setState(() {
        _extraNotifications.addAll(
          res.items.where((n) => !existingIds.contains(n.id)),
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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openTarget(NotificationItem item) {
    final link = item.link.toLowerCase();
    if (link.contains('payment')) {
      context.push(RouteNames.paymentsPath);
    } else if (link.contains('order')) {
      context.push(RouteNames.ordersPath);
    } else if (link.contains('monthly_card') && item.customerId > 0) {
      context.push('${RouteNames.customerCardsPath}?id=${item.customerId}');
    }
  }

  Future<void> _openComposeSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ComposeNotificationSheet(),
    );
  }

  Future<void> _openDiagnosticsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _MessagingDiagnosticsSheet(),
    );
  }

  Future<void> _confirmCleanup() async {
    final days = await showDialog<int>(
      context: context,
      builder: (ctx) => const _CleanupDaysDialog(),
    );
    if (days == null || !mounted) return;

    final deleted = await ref
        .read(notificationControllerProvider.notifier)
        .cleanupOld(retentionDays: days.clamp(1, 365));
    if (!mounted) return;
    if (deleted != null) {
      McToast.showSuccess(context, 'Removed $deleted older notifications');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(notificationControllerProvider).error ?? 'Cleanup failed',
        ),
      );
    }
  }

  Future<void> _deleteItem(NotificationItem item) async {
    final ok = await ref
        .read(notificationControllerProvider.notifier)
        .deleteNotification(item.id);
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Notification removed');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(notificationControllerProvider).error ?? 'Delete failed',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).role;
    if (_lastTypeFilter != _typeFilter) {
      _lastTypeFilter = _typeFilter;
      _resetPagination();
    }
    // Later pages belong to this specific first-page result.
    ref.listen(notificationsListProvider(_typeFilter), (previous, next) {
      if (next.isLoading) _resetPagination();
    });
    final listAsync = ref.watch(notificationsListProvider(_typeFilter));
    final loadedItems = listAsync.value?.items;
    if (loadedItems != null && loadedItems.isNotEmpty) {
      final maxId = loadedItems.fold<int>(
        0,
        (best, item) => item.id > best ? item.id : best,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          markNotificationsSeen(ref, maxId);
        }
      });
    }
    final q = _searchController.text.trim().toLowerCase();

    return McScaffold(
      title: 'Notifications',
      enableDrawer: true,
      actions: [
        if (role == AppUserRole.vendor || role == AppUserRole.driver)
          IconButton(
            tooltip: 'Send Notification',
            icon: const Icon(Icons.send_rounded, color: AppColors.surface),
            onPressed: _openComposeSheet,
          ),
        if (role == AppUserRole.vendor)
          IconButton(
            tooltip: 'Cleanup Old',
            icon: const Icon(
              Icons.cleaning_services_outlined,
              color: AppColors.surface,
            ),
            onPressed: _confirmCleanup,
          ),
        if (role == AppUserRole.vendor)
          IconButton(
            tooltip: 'Messaging Status',
            icon: const Icon(
              Icons.health_and_safety_outlined,
              color: AppColors.surface,
            ),
            onPressed: _openDiagnosticsSheet,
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
                McTextField(
                  hintText: 'Search by customer, title or message...',
                  prefixIcon: Icons.search_rounded,
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _TypeChip(
                        label: 'All',
                        selected: _typeFilter == null,
                        onTap: () => setState(() => _typeFilter = null),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _TypeChip(
                        label: 'Payments',
                        selected: _typeFilter == 'wallet',
                        onTap: () => setState(() => _typeFilter = 'wallet'),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _TypeChip(
                        label: 'Deliveries',
                        selected: _typeFilter == 'card-visit',
                        onTap: () => setState(() => _typeFilter = 'card-visit'),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _TypeChip(
                        label: 'Orders',
                        selected: _typeFilter == 'check-list',
                        onTap: () => setState(() => _typeFilter = 'check-list'),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _TypeChip(
                        label: 'Alerts',
                        selected: _typeFilter == 'alert',
                        onTap: () => setState(() => _typeFilter = 'alert'),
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
                setState(_resetPagination);
                ref.invalidate(notificationsListProvider);
              },
              child: listAsync.when(
                loading: () =>
                    const McLoadingShimmer(itemCount: 4, itemHeight: 84),
                error: (err, _) => McErrorView(
                  message: extractErrorMessage(err),
                  onRetry: () {
                    setState(_resetPagination);
                    ref.invalidate(notificationsListProvider);
                  },
                ),
                data: (res) {
                  final page1Ids = res.items.map((n) => n.id).toSet();
                  final allRaw = [
                    ...res.items,
                    ..._extraNotifications
                        .where((n) => !page1Ids.contains(n.id)),
                  ];
                  final hasMore = allRaw.length < res.total;
                  final items = allRaw.where((n) {
                    if (q.isEmpty) return true;
                    return n.title.toLowerCase().contains(q) ||
                        n.text.toLowerCase().contains(q) ||
                        (n.customerName?.toLowerCase().contains(q) ?? false);
                  }).toList();

                  if (items.isEmpty && !hasMore) {
                    return const McEmptyState(
                      title: 'No notifications yet',
                      subtitle:
                          'Delivery updates, payment reminders, and order alerts appear here.',
                      icon: Icons.notifications_none_rounded,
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
                          onLoadMore: _loadMore,
                        );
                      }
                      final item = items[idx];
                      final (icon, color, bg) = switch (item.type) {
                        'wallet' => (
                            Icons.account_balance_wallet_outlined,
                            AppColors.activeGreen,
                            AppColors.activeGreenBg,
                          ),
                        'card-visit' => (
                            Icons.local_drink_outlined,
                            AppColors.primaryBlue,
                            AppColors.skyTint,
                          ),
                        'check-list' => (
                            Icons.receipt_long_outlined,
                            AppColors.warning,
                            AppColors.warningBg,
                          ),
                        _ => (
                            Icons.notifications_active_outlined,
                            AppColors.primaryBlue,
                            AppColors.skyTint,
                          ),
                      };

                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          onTap: () => _openTarget(item),
                          leading: CircleAvatar(
                            backgroundColor: bg,
                            child: Icon(icon, color: color, size: 20),
                          ),
                          title: Text(
                            item.title.isNotEmpty
                                ? item.title
                                : (item.customerName ?? 'Notification'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.text),
                              const SizedBox(height: 2),
                              Text(
                                '${item.datetime.isNotEmpty ? item.datetime : item.date}'
                                '${item.customerName != null ? ' • ${item.customerName}' : ''}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.mutedText,
                            ),
                            onPressed: () => _deleteItem(item),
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

class _ComposeNotificationSheet extends ConsumerStatefulWidget {
  const _ComposeNotificationSheet();

  @override
  ConsumerState<_ComposeNotificationSheet> createState() =>
      _ComposeNotificationSheetState();
}

class _ComposeNotificationSheetState
    extends ConsumerState<_ComposeNotificationSheet> {
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  CustomerItem? _selectedCustomer;
  bool _sendEmail = false;
  bool _sendPush = true;

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedCustomer == null) {
      McToast.showError(context, 'Select a customer');
      return;
    }
    if (_titleController.text.trim().isEmpty ||
        _messageController.text.trim().isEmpty) {
      McToast.showError(context, 'Enter title and message');
      return;
    }

    final created = await ref
        .read(notificationControllerProvider.notifier)
        .sendNotification(
          customerId: _selectedCustomer!.customerId,
          title: _titleController.text.trim(),
          text: _messageController.text.trim(),
          sendEmail: _sendEmail,
          sendPush: _sendPush,
        );
    if (!mounted) return;
    if (created != null) {
      McToast.showSuccess(context, 'Notification sent');
      Navigator.pop(context);
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(notificationControllerProvider).error ?? 'Send failed',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customers =
        ref.watch(allActiveCustomersProvider).value ?? const <CustomerItem>[];
    final isSending = ref.watch(notificationControllerProvider).isLoading;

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
              'Send Notification',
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
              onChanged: (c) => setState(() => _selectedCustomer = c),
            ),
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Title',
              hintText: 'e.g., Holiday Delivery Notice',
              controller: _titleController,
            ),
            const SizedBox(height: AppSpacing.md),
            McTextField(
              labelText: 'Message',
              hintText: 'Enter notification message',
              controller: _messageController,
              maxLines: 3,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Also send FCM Push Notification'),
              value: _sendPush,
              onChanged: (v) => setState(() => _sendPush = v ?? true),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Also send Email (if customer email exists)'),
              value: _sendEmail,
              onChanged: (v) => setState(() => _sendEmail = v ?? false),
            ),
            const SizedBox(height: AppSpacing.md),
            McPrimaryButton(
              label: 'Send Now',
              icon: Icons.send_rounded,
              isLoading: isSending,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _MessagingDiagnosticsSheet extends ConsumerStatefulWidget {
  const _MessagingDiagnosticsSheet();

  @override
  ConsumerState<_MessagingDiagnosticsSheet> createState() =>
      _MessagingDiagnosticsSheetState();
}

class _MessagingDiagnosticsSheetState
    extends ConsumerState<_MessagingDiagnosticsSheet> {
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendTestEmail() async {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      McToast.showError(context, 'Enter valid email address');
      return;
    }
    final ok = await ref
        .read(notificationControllerProvider.notifier)
        .sendTestEmail(toEmail: email);
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Test email triggered');
    } else {
      McToast.showError(
        context,
        extractErrorMessage(
          ref.read(notificationControllerProvider).error ?? 'Test email failed',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(messagingStatusProvider);
    final isSending = ref.watch(notificationControllerProvider).isLoading;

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
              'Messaging Status & Email Test',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            statusAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (err, _) => Text(extractErrorMessage(err)),
              data: (s) => Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.email_outlined),
                    title: Text('Email (${s.emailProvider})'),
                    trailing: Text(
                      s.smtpConfigured ? 'Configured' : 'Inactive',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: s.smtpConfigured
                            ? AppColors.activeGreen
                            : AppColors.slate,
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: const Text('FCM Push'),
                    trailing: Text(
                      s.pushEnabled ? 'Enabled' : 'Disabled',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: s.pushEnabled
                            ? AppColors.activeGreen
                            : AppColors.slate,
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.chat_outlined),
                    title: const Text('WhatsApp Cloud API'),
                    trailing: Text(
                      s.whatsappStatus,
                      style: const TextStyle(color: AppColors.slate),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            McTextField(
              labelText: 'Test Email Recipient',
              hintText: 'you@example.com',
              prefixIcon: Icons.email_outlined,
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: AppSpacing.md),
            McPrimaryButton(
              label: 'Send Test Email',
              isLoading: isSending,
              onPressed: _sendTestEmail,
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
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

class _CleanupDaysDialog extends StatefulWidget {
  const _CleanupDaysDialog();

  @override
  State<_CleanupDaysDialog> createState() => _CleanupDaysDialogState();
}

class _CleanupDaysDialogState extends State<_CleanupDaysDialog> {
  final TextEditingController _daysCtrl = TextEditingController(text: '10');

  @override
  void dispose() {
    _daysCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cleanup Old Notifications'),
      content: McTextField(
        labelText: 'Keep recent days',
        hintText: '10',
        controller: _daysCtrl,
        keyboardType: TextInputType.number,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final days = int.tryParse(_daysCtrl.text.trim()) ?? 10;
            Navigator.pop(context, days);
          },
          child: const Text('Cleanup'),
        ),
      ],
    );
  }
}
