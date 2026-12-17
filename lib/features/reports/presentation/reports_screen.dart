import 'report_download.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/report_models.dart';
import '../data/repositories/report_repository.dart';
import '../providers/report_providers.dart';

/// Reports screen (`Bottom Tab 3`): matches Proposed UI Image 1 Screen 4 (`fl_chart` + PDF/CSV downloads).
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  int _periodIndex = 0; // 0: Daily, 1: Monthly, 2: Custom
  int _categoryIndex = 0; // 0: Jar Sales, 1: Payments, 2: Drivers
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  bool _isDownloading = false;

  final List<CardReportCustomerBucket> _extraCardCustomers = [];
  ReportPagination? _cardPagination;
  bool _loadingMoreCards = false;

  final List<PaymentReportCustomerBucket> _extraPaymentCustomers = [];
  ReportPagination? _paymentPagination;
  bool _loadingMorePayments = false;

  final List<DriverReportBucket> _extraDrivers = [];
  ReportPagination? _driverPagination;
  bool _loadingMoreDrivers = false;

  void _resetPagination() {
    _extraCardCustomers.clear();
    _cardPagination = null;
    _loadingMoreCards = false;
    _extraPaymentCustomers.clear();
    _paymentPagination = null;
    _loadingMorePayments = false;
    _extraDrivers.clear();
    _driverPagination = null;
    _loadingMoreDrivers = false;
  }

  void _onPeriodChanged(int idx) {
    final now = DateTime.now();
    setState(() {
      _periodIndex = idx;
      if (idx == 0) {
        _fromDate = now;
        _toDate = now;
      } else if (idx == 1) {
        _fromDate = DateTime(now.year, now.month, 1);
        _toDate = now;
      }
      _resetPagination();
    });
  }

  ReportRangeQuery get _query => ReportRangeQuery(
        fromDate: Formatters.isoDate(_fromDate),
        toDate: Formatters.isoDate(_toDate),
      );

  Future<void> _downloadReport({
    required String endpoint,
    required String format,
    required String filenamePrefix,
  }) async {
    setState(() => _isDownloading = true);
    try {
      final name = await downloadReportFile(
        context: context, repository: ref.read(reportRepositoryProvider),
        files: ref.read(fileDownloadServiceProvider), endpoint: endpoint,
        format: format, from: _query.fromDate, to: _query.toDate,
        baseName: '${filenamePrefix}_${_query.fromDate}_${_query.toDate}',
        share: format == 'csv',
      );
      if (mounted && name != null) {
        McToast.showSuccess(context, 'Saved $name');
      }
    } catch (err) {
      if (mounted) {
        await McToast.showPlanAwareError(
          context,
          error: err,
          message: extractErrorMessage(err),
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).role;
    final l10n = ref.watch(l10nProvider);
    final allowDriverReport = role != AppUserRole.customer;
    if (!allowDriverReport && _categoryIndex == 2) {
      _categoryIndex = 0;
    }

    final reportEndpoint = switch (_categoryIndex) {
      1 => ApiEndpoints.reportsPayments,
      2 => ApiEndpoints.reportsDrivers,
      _ => ApiEndpoints.reportsCards,
    };
    final reportPrefix = switch (_categoryIndex) {
      1 => 'payments_report',
      2 => 'drivers_report',
      _ => 'cards_report',
    };

    return RefreshIndicator(
      onRefresh: () async {
        setState(_resetPagination);
        ref.invalidate(cardReportProvider);
        ref.invalidate(paymentReportProvider);
        ref.invalidate(driverReportProvider);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          McSegmentedTabs(
            tabs: const ['Daily', 'Monthly', 'Custom'],
            selectedIndex: _periodIndex,
            onChanged: _onPeriodChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(l10n.tr('daily_report_011', defaultValue: 'Jar Sales')),
                  selected: _categoryIndex == 0,
                  onSelected: (_) => setState(() => _categoryIndex = 0),
                ),
                const SizedBox(width: AppSpacing.xs),
                ChoiceChip(
                  label: Text(
                    l10n.tr('daily_payment_report_015', defaultValue: 'Payments'),
                  ),
                  selected: _categoryIndex == 1,
                  onSelected: (_) => setState(() => _categoryIndex = 1),
                ),
                if (allowDriverReport) ...[
                  const SizedBox(width: AppSpacing.xs),
                  ChoiceChip(
                    label: Text(l10n.tr('driver_reports', defaultValue: 'Drivers')),
                    selected: _categoryIndex == 2,
                    onSelected: (_) => setState(() => _categoryIndex = 2),
                  ),
                ],
              ],
            ),
          ),
          if (_periodIndex == 2) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: McDateField(
                    label: 'From',
                    selectedDate: _fromDate,
                    onDateSelected: (d) => setState(() {
                      _fromDate = d;
                      _resetPagination();
                    }),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: McDateField(
                    label: 'To',
                    selectedDate: _toDate,
                    onDateSelected: (d) => setState(() {
                      _toDate = d;
                      _resetPagination();
                    }),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),

          if (_categoryIndex == 0)
            _buildCardReportView(context, ref.watch(cardReportProvider(_query)))
          else if (_categoryIndex == 1)
            _buildPaymentReportView(
              context,
              ref.watch(paymentReportProvider(_query)),
            )
          else
            _buildDriverReportView(
              context,
              ref.watch(driverReportProvider(_query)),
            ),

          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent Reports',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (_isDownloading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          McReportListTile(
            dateLabel: '${_query.fromDate} → ${_query.toDate}',
            title: 'Download PDF Report',
            onDownload: _isDownloading
                ? null
                : () => _downloadReport(
                      endpoint: reportEndpoint,
                      format: 'pdf',
                      filenamePrefix: reportPrefix,
                    ),
          ),
          const SizedBox(height: AppSpacing.sm),
          McReportListTile(
            dateLabel: '${_query.fromDate} → ${_query.toDate}',
            title: 'Export CSV Spreadsheet',
            onDownload: _isDownloading
                ? null
                : () => _downloadReport(
                      endpoint: reportEndpoint,
                      format: 'csv',
                      filenamePrefix: reportPrefix,
                    ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadMoreCards(ReportPagination current) async {
    if (_loadingMoreCards || !current.hasMore) return;
    setState(() => _loadingMoreCards = true);
    try {
      final next = await ref.read(reportRepositoryProvider).getCardReport(
            fromDate: _query.fromDate,
            toDate: _query.toDate,
            page: current.page + 1,
            limit: current.limit,
          );
      if (!mounted) return;
      setState(() {
        final seen = _extraCardCustomers.map((c) => c.customerId).toSet();
        for (final c in next.customers) {
          if (seen.add(c.customerId)) _extraCardCustomers.add(c);
        }
        _cardPagination = next.pagination;
      });
    } catch (err) {
      if (mounted) McToast.showError(context, extractErrorMessage(err));
    } finally {
      if (mounted) setState(() => _loadingMoreCards = false);
    }
  }

  Future<void> _loadMorePayments(ReportPagination current) async {
    if (_loadingMorePayments || !current.hasMore) return;
    setState(() => _loadingMorePayments = true);
    try {
      final next = await ref.read(reportRepositoryProvider).getPaymentReport(
            fromDate: _query.fromDate,
            toDate: _query.toDate,
            page: current.page + 1,
            limit: current.limit,
          );
      if (!mounted) return;
      setState(() {
        final seen = _extraPaymentCustomers.map((c) => c.customerId).toSet();
        for (final c in next.customers) {
          if (seen.add(c.customerId)) _extraPaymentCustomers.add(c);
        }
        _paymentPagination = next.pagination;
      });
    } catch (err) {
      if (mounted) McToast.showError(context, extractErrorMessage(err));
    } finally {
      if (mounted) setState(() => _loadingMorePayments = false);
    }
  }

  Future<void> _loadMoreDrivers(ReportPagination current) async {
    if (_loadingMoreDrivers || !current.hasMore) return;
    setState(() => _loadingMoreDrivers = true);
    try {
      final next = await ref.read(reportRepositoryProvider).getDriverReport(
            fromDate: _query.fromDate,
            toDate: _query.toDate,
            page: current.page + 1,
            limit: current.limit,
          );
      if (!mounted) return;
      setState(() {
        final seen = _extraDrivers.map((d) => d.driverId).toSet();
        for (final d in next.drivers) {
          if (seen.add(d.driverId)) _extraDrivers.add(d);
        }
        _driverPagination = next.pagination;
      });
    } catch (err) {
      if (mounted) McToast.showError(context, extractErrorMessage(err));
    } finally {
      if (mounted) setState(() => _loadingMoreDrivers = false);
    }
  }

  Widget _buildCardReportView(
    BuildContext context,
    AsyncValue<CardReportResponse> async,
  ) {
    return async.when(
      loading: () => const McLoadingShimmer(itemCount: 3, itemHeight: 110),
      error: (err, _) => McErrorView(
        message: extractErrorMessage(err),
        onRetry: () => ref.invalidate(cardReportProvider),
      ),
      data: (report) {
        final points = report.buildChartPoints();
        final seenIds = report.customers.map((c) => c.customerId).toSet();
        final allCustomers = [
          ...report.customers,
          ..._extraCardCustomers.where((c) => seenIds.add(c.customerId)),
        ];
        final pagination = _cardPagination ?? report.pagination;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BarChartCard(
              title: _periodIndex == 0 ? 'Daily Report' : 'Sales Chart',
              points: points,
            ),
            const SizedBox(height: AppSpacing.md),
            _SummaryTriCard(
              title: 'Summary',
              firstLabel: 'Total Sold',
              firstValue: '${report.totalSold.toInt()}',
              secondLabel: 'Balance',
              secondValue: '${report.totalBalance}',
              thirdLabel: 'Amount',
              thirdValue: Formatters.currency(report.totalAmount),
            ),
            if (allCustomers.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              ...allCustomers.map(
                (c) => Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                  child: ListTile(
                    title: Text(
                      c.customerName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Sold: ${c.sold.toInt()} • Empty: ${c.empty} • Bal: ${c.latestBalance}',
                    ),
                    trailing: Text(
                      Formatters.currency(c.amount),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ),
              ),
              if (pagination.hasMore)
                McLoadMoreFooter(
                  loadedCount: allCustomers.length,
                  totalCount: pagination.total,
                  isLoading: _loadingMoreCards,
                  onLoadMore: () => _loadMoreCards(pagination),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPaymentReportView(
    BuildContext context,
    AsyncValue<PaymentReportResponse> async,
  ) {
    return async.when(
      loading: () => const McLoadingShimmer(itemCount: 3, itemHeight: 110),
      error: (err, _) => McErrorView(
        message: extractErrorMessage(err),
        onRetry: () => ref.invalidate(paymentReportProvider),
      ),
      data: (report) {
        final points = report.buildChartPoints();
        final seenIds = report.customers.map((c) => c.customerId).toSet();
        final allCustomers = [
          ...report.customers,
          ..._extraPaymentCustomers.where((c) => seenIds.add(c.customerId)),
        ];
        final pagination = _paymentPagination ?? report.pagination;
        final totalCustomerCount =
            pagination.total > 0 ? pagination.total : allCustomers.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BarChartCard(title: 'Collection Chart', points: points),
            const SizedBox(height: AppSpacing.md),
            _SummaryTriCard(
              title: 'Summary',
              firstLabel: 'Collected',
              firstValue: Formatters.currency(report.grandTotal),
              secondLabel: 'Customers',
              secondValue: '$totalCustomerCount',
              thirdLabel: 'Avg / Cust',
              thirdValue: Formatters.currency(
                totalCustomerCount == 0
                    ? 0
                    : report.grandTotal / totalCustomerCount,
              ),
            ),
            if (allCustomers.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              ...allCustomers.map(
                (c) => Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                  child: ListTile(
                    title: Text(
                      c.customerName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${c.paymentCount} payment(s)'),
                    trailing: Text(
                      Formatters.currency(c.totalAmount),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.activeGreen,
                      ),
                    ),
                  ),
                ),
              ),
              if (pagination.hasMore)
                McLoadMoreFooter(
                  loadedCount: allCustomers.length,
                  totalCount: pagination.total,
                  isLoading: _loadingMorePayments,
                  onLoadMore: () => _loadMorePayments(pagination),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildDriverReportView(
    BuildContext context,
    AsyncValue<DriverReportResponse> async,
  ) {
    return async.when(
      loading: () => const McLoadingShimmer(itemCount: 3, itemHeight: 110),
      error: (err, _) => McErrorView(
        message: extractErrorMessage(err),
        onRetry: () => ref.invalidate(driverReportProvider),
      ),
      data: (report) {
        final points = report.buildChartPoints();
        final seenIds = report.drivers.map((d) => d.driverId).toSet();
        final allDrivers = [
          ...report.drivers,
          ..._extraDrivers.where((d) => seenIds.add(d.driverId)),
        ];
        final pagination = _driverPagination ?? report.pagination;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BarChartCard(title: 'Driver Deliveries', points: points),
            const SizedBox(height: AppSpacing.md),
            _SummaryTriCard(
              title: 'Summary',
              firstLabel: 'Sold Qty',
              firstValue: '${report.soldQty.toInt()}',
              secondLabel: 'Sales',
              secondValue: Formatters.currency(report.saleAmount),
              thirdLabel: 'Collected',
              thirdValue: Formatters.currency(report.collectedAmount),
            ),
            if (allDrivers.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              ...allDrivers.map(
                (d) => Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                  child: ListTile(
                    title: Text(
                      d.driverName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Sold: ${d.soldQty.toInt()} • Sales: ${Formatters.currency(d.saleAmount)}',
                    ),
                    trailing: Text(
                      Formatters.currency(d.collectedAmount),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ),
              ),
              if (pagination.hasMore)
                McLoadMoreFooter(
                  loadedCount: allDrivers.length,
                  totalCount: pagination.total,
                  isLoading: _loadingMoreDrivers,
                  onLoadMore: () => _loadMoreDrivers(pagination),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _BarChartCard extends StatelessWidget {
  const _BarChartCard({required this.title, required this.points});

  final String title;
  final List<ReportChartPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxY = points.fold<double>(
      10,
      (prev, p) => p.value > prev ? p.value : prev,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.bar_chart_rounded,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (points.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Center(
                  child: Text(
                    'No chart data in selected period',
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                ),
              )
            else
              SizedBox(
                height: 170,
                child: BarChart(
                  BarChartData(
                    maxY: maxY * 1.25,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => AppColors.controlNavy,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          return BarTooltipItem(
                            rod.toY % 1 == 0
                                ? '${rod.toY.toInt()}'
                                : rod.toY.toStringAsFixed(1),
                            const TextStyle(
                              color: AppColors.surface,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final i = value.toInt();
                            if (i < 0 || i >= points.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                points[i].label,
                                style: const TextStyle(
                                  color: AppColors.slate,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(points.length, (i) {
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: points[i].value,
                            width: 18,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            gradient: AppColors.headerGradient,
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryTriCard extends StatelessWidget {
  const _SummaryTriCard({
    required this.title,
    required this.firstLabel,
    required this.firstValue,
    required this.secondLabel,
    required this.secondValue,
    required this.thirdLabel,
    required this.thirdValue,
  });

  final String title;
  final String firstLabel;
  final String firstValue;
  final String secondLabel;
  final String secondValue;
  final String thirdLabel;
  final String thirdValue;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.pie_chart_rounded,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                _TriCol(label: firstLabel, value: firstValue),
                _TriCol(label: secondLabel, value: secondValue),
                _TriCol(label: thirdLabel, value: thirdValue),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TriCol extends StatelessWidget {
  const _TriCol({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.slate, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.controlNavy,
            ),
          ),
        ],
      ),
    );
  }
}
