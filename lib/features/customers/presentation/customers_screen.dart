import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/customer_models.dart';
import '../data/repositories/customer_repository.dart';
import '../providers/customer_providers.dart';
import 'qr_scanner_screen.dart';

/// Customers List screen (Bottom Tab 1) matching Proposed UI Image 1.
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _searchCtrl = TextEditingController();
  int _typeTab = 0; // 0 = Regular, 1 = Event Organiser, 2 = Suspended
  String _search = '';
  final List<CustomerItem> _extraCustomers = [];
  int _loadedPage = 1;
  bool _loadingMore = false;
  CustomerFilter? _lastFilter;

  int _pageGeneration = 0;

  void _resetPagination() {
    _pageGeneration++;
    _extraCustomers.clear();
    _loadedPage = 1;
    _loadingMore = false;
  }

  Future<void> _loadMore(CustomerFilter filter, int totalPages) async {
    if (_loadingMore || _loadedPage >= totalPages) return;
    final generation = _pageGeneration;
    setState(() => _loadingMore = true);
    try {
      final nextPage = _loadedPage + 1;
      final res = await ref.read(customerRepositoryProvider).listCustomers(
            page: nextPage,
            perPage: 50,
            search: filter.search,
            eventCustomer: filter.eventCustomer,
            status: filter.status,
          );
      if (!mounted || generation != _pageGeneration || filter != _filter) return;
      final existingIds = _extraCustomers.map((c) => c.customerId).toSet();
      setState(() {
        _extraCustomers.addAll(
          res.items.where((c) => !existingIds.contains(c.customerId)),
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

  CustomerFilter get _filter => switch (_typeTab) {
        1 => CustomerFilter(
            search: _search,
            eventCustomer: 'yes',
            status: 'active',
          ),
        2 => CustomerFilter(
            search: _search,
            eventCustomer: 'all',
            status: 'suspend',
          ),
        _ => CustomerFilter(
            search: _search,
            eventCustomer: 'no',
            status: 'active',
          ),
      };

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openQrScanner() async {
    final scanned = await QrScannerScreen.show(context);
    if (scanned == null || scanned.isEmpty || !mounted) return;

    // Supports both plain customerId and legacy "<name>/<customerId>" payload
    final parts = scanned.split('/');
    final idCandidate = int.tryParse(scanned.trim()) ??
        (parts.length >= 2 ? int.tryParse(parts.last.trim()) : null);
    if (idCandidate != null && idCandidate > 0) {
      context.push('${RouteNames.customerDetailPath}?id=$idCandidate');
    } else {
      McToast.showInfo(context, 'Scanned QR: $scanned');
    }
  }

  Future<void> _moveCustomerPositionDialog(
    CustomerItem customer,
    int currentPos,
    int totalCount,
  ) async {
    final targetPos = await showDialog<int>(
      context: context,
      builder: (_) => _MoveCustomerPositionDialog(
        customerName: customer.name,
        currentPos: currentPos,
        totalCount: totalCount,
      ),
    );

    if (targetPos == null || targetPos == currentPos || !mounted) return;
    final ok = await ref.read(customerControllerProvider.notifier).moveCustomerPosition(
          customerId: customer.customerId,
          position: targetPos,
        );
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Moved ${customer.name} to #$targetPos');
    } else {
      final err = ref.read(customerControllerProvider).error;
      McToast.showError(
        context,
        err != null ? extractErrorMessage(err) : 'Failed to move customer',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final role = ref.watch(sessionProvider).role;
    final filter = _filter;
    if (_lastFilter != filter) {
      _lastFilter = filter;
      _resetPagination();
    }
    final pageQuery = CustomerPageQuery(filter: filter);
    // Later pages belong to this specific first-page result.
    ref.listen(customersPageProvider(pageQuery), (previous, next) {
      if (next.isLoading) _resetPagination();
    });
    final customersAsync = ref.watch(customersPageProvider(pageQuery));

    return Column(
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
              Row(
                children: [
                  Expanded(
                    child: McTextField(
                      controller: _searchCtrl,
                      hintText: l10n.tr(
                        'search_by_customer_name_146',
                        defaultValue: 'Search By Customer Name',
                      ),
                      prefixIcon: Icons.search_rounded,
                      suffixWidget: _search.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _search = '');
                              },
                            )
                          : null,
                      onChanged: (v) => setState(() => _search = v.trim()),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton.filledTonal(
                    tooltip: 'Scan Customer QR',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.skyTint,
                      foregroundColor: AppColors.primaryBlue,
                    ),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    onPressed: _openQrScanner,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton.filled(
                    tooltip: l10n.tr(
                      'add_new_customer_065',
                      defaultValue: 'Add New Customer',
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: AppColors.surface,
                    ),
                    icon: const Icon(Icons.add_rounded),
                    onPressed: () => context.push(RouteNames.addCustomerPath),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              McSegmentedTabs(
                tabs: [
                  l10n.tr('regular_customer_033', defaultValue: 'Regular'),
                  l10n.tr('event_organiser_034', defaultValue: 'Event'),
                  if (role == AppUserRole.vendor)
                    l10n.tr('suspended_tab', defaultValue: 'Suspended'),
                ],
                selectedIndex: _typeTab,
                onChanged: (idx) => setState(() => _typeTab = idx),
              ),
            ],
          ),
        ),
        Expanded(
          child: customersAsync.when(
            loading: () => const McLoadingShimmer(itemCount: 6, itemHeight: 74),
            error: (err, _) => McErrorView(
              message: extractErrorMessage(err),
              onRetry: () {
                _resetPagination();
                ref.invalidate(customersPageProvider(pageQuery));
              },
            ),
            data: (pageResult) {
              final page1Ids =
                  pageResult.items.map((c) => c.customerId).toSet();
              final customers = [
                ...pageResult.items,
                ..._extraCustomers.where(
                  (c) => !page1Ids.contains(c.customerId),
                ),
              ];
              final total = pageResult.meta?.total ?? customers.length;
              final totalPages = pageResult.meta?.totalPages ?? 1;
              final hasMore = _loadedPage < totalPages;

              if (customers.isEmpty) {
                return McEmptyState(
                  icon: Icons.groups_outlined,
                  title: l10n.tr(
                    'no_customers_found',
                    defaultValue: 'No customers found',
                  ),
                  subtitle: _search.isNotEmpty
                      ? 'No customers match "$_search".'
                      : l10n.tr(
                          'tap_plus_first_customer',
                          defaultValue: 'Tap + to add your first customer.',
                        ),
                  actionLabel: l10n.tr(
                    'add_customer_182',
                    defaultValue: 'Add Customer',
                  ),
                  onAction: () => context.push(RouteNames.addCustomerPath),
                );
              }

              return RefreshIndicator(
                onRefresh: () {
                  setState(_resetPagination);
                  return ref.refresh(customersPageProvider(pageQuery).future);
                },
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  itemCount: customers.length + (hasMore ? 1 : 0),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    if (index >= customers.length) {
                      return McLoadMoreFooter(
                        loadedCount: customers.length,
                        totalCount: total,
                        isLoading: _loadingMore,
                        label: l10n.tr('load_more', defaultValue: 'Load More'),
                        onLoadMore: () => _loadMore(filter, totalPages),
                      );
                    }

                    final customer = customers[index];
                    final canReorder =
                        role == AppUserRole.vendor && _search.trim().isEmpty;
                    return McCustomerCard(
                      name: customer.name,
                      phone: customer.contact ?? 'Protected',
                      isActive: customer.isActive,
                      positionNumber: index + 1,
                      onPositionTap: canReorder
                          ? () => _moveCustomerPositionDialog(
                                customer,
                                index + 1,
                                total,
                              )
                          : null,
                      onTap: () => context.push(
                        '${RouteNames.customerDetailPath}?id=${customer.customerId}',
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MoveCustomerPositionDialog extends StatefulWidget {
  const _MoveCustomerPositionDialog({
    required this.customerName,
    required this.currentPos,
    required this.totalCount,
  });

  final String customerName;
  final int currentPos;
  final int totalCount;

  @override
  State<_MoveCustomerPositionDialog> createState() =>
      _MoveCustomerPositionDialogState();
}

class _MoveCustomerPositionDialogState
    extends State<_MoveCustomerPositionDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: '${widget.currentPos}');
  String? _errorText;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Move #${widget.currentPos} ${widget.customerName}'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) {
          if (_errorText != null) setState(() => _errorText = null);
        },
        decoration: InputDecoration(
          labelText: 'New position (1 to ${widget.totalCount})',
          errorText: _errorText,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final parsed = int.tryParse(_ctrl.text.trim());
            if (parsed == null || parsed < 1 || parsed > widget.totalCount) {
              setState(() {
                _errorText = 'Enter a number between 1 and ${widget.totalCount}';
              });
              return;
            }
            Navigator.pop(context, parsed);
          },
          child: const Text('Move'),
        ),
      ],
    );
  }
}
