import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../reports/presentation/report_download.dart';
import '../../reports/data/repositories/report_repository.dart';
import '../data/repositories/payment_repository.dart';

enum PaymentPeriod {
  daily,
  monthly,
  yearly,
  custom;

  DateTimeRange range(DateTime day, DateTime today) {
    final start = switch (this) {
      monthly => DateTime(day.year, day.month),
      yearly => DateTime(day.year),
      _ => day,
    };
    final end = switch (this) {
      monthly => DateTime(day.year, day.month + 1, 0),
      yearly => DateTime(day.year, 12, 31),
      _ => day,
    };
    return DateTimeRange(start: start, end: end.isAfter(today) ? today : end);
  }
}

class PaymentExportSheet extends ConsumerStatefulWidget {
  const PaymentExportSheet({super.key});

  @override
  ConsumerState<PaymentExportSheet> createState() => _PaymentExportSheetState();
}

class _PaymentExportSheetState extends ConsumerState<PaymentExportSheet> {
  final today = DateUtils.dateOnly(DateTime.now());
  late DateTimeRange dates = DateTimeRange(start: today, end: today);
  var period = PaymentPeriod.daily;
  bool ledger = false;
  bool busy = false;
  String format = 'pdf';

  Future<void> pick(PaymentPeriod next) async {
    final first = DateTime(2000);
    final initial = dates.start;
    DateTimeRange? result;
    if (next == PaymentPeriod.custom) {
      result = await showDateRangePicker(
        context: context,
        firstDate: first,
        lastDate: today,
        initialDateRange: dates,
      );
    } else {
      final day = await showDatePicker(
        context: context,
        firstDate: first,
        lastDate: today,
        initialDate: next == period ? initial : today,
        initialDatePickerMode: next == PaymentPeriod.yearly
            ? DatePickerMode.year
            : DatePickerMode.day,
        helpText: switch (next) {
          PaymentPeriod.monthly => 'Choose any day in the month',
          PaymentPeriod.yearly => 'Choose any day in the year',
          _ => 'Choose collection date',
        },
      );
      if (day != null) result = next.range(day, today);
    }
    if (!mounted || result == null) return;
    setState(() {
      period = next;
      dates = result!;
    });
  }

  Future<void> export(bool share) async {
    if (busy) return;
    setState(() => busy = true);
    final from = Formatters.isoDate(dates.start);
    final to = Formatters.isoDate(dates.end);
    try {
      final files = ref.read(fileDownloadServiceProvider);
      final String name;
      if (ledger) {
        name = 'customer_balances_${Formatters.isoDate(today)}.csv';
        final bytes = await ref.read(paymentRepositoryProvider).exportCsv();
        if (!mounted) return;
        if (bytes.isEmpty) {
          McToast.showInfo(context, 'No records to export.');
          return;
        }
        await files.saveAndOpenBytes(bytes: bytes, filename: name, shareOnly: share, keepFile: !share);
      } else {
        final saved = await downloadReportFile(
          context: context, repository: ref.read(reportRepositoryProvider), files: files,
          endpoint: ApiEndpoints.reportsPayments, format: format, from: from, to: to,
          baseName: 'collections_${from}_to_$to', share: share, keepFile: !share,
        );
        if (saved == null) return;
        name = saved;
      }
      if (!mounted) return;
      if (!share) McToast.showSuccess(context, 'Saved $name in app documents');
      Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        await McToast.showPlanAwareError(
          context,
          error: error,
          message: extractErrorMessage(error),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('d MMM yyyy');
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: AbsorbPointer(
          absorbing: busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Download payment report',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Collections')),
                  ButtonSegment(value: true, label: Text('Outstanding')),
                ],
                selected: {ledger},
                onSelectionChanged: (v) => setState(() => ledger = v.first),
              ),
              const SizedBox(height: 16),
              if (ledger)
                const Text(
                  'Current balances for all customers, including dues, advances and settled accounts. CSV only.',
                )
              else ...[
                Wrap(
                  spacing: 6,
                  children: [
                    for (final p in PaymentPeriod.values)
                      ChoiceChip(
                        label: Text(toBeginningOfSentenceCase(p.name)),
                        selected: period == p,
                        onSelected: (_) => pick(p),
                      ),
                  ],
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.date_range),
                  title: Text(
                    dates.start == dates.end
                        ? date.format(dates.start)
                        : '${date.format(dates.start)} - ${date.format(dates.end)}',
                  ),
                  trailing: const Icon(Icons.edit_calendar_outlined),
                  onTap: () => pick(period),
                ),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'pdf', label: Text('PDF')),
                    ButtonSegment(value: 'csv', label: Text('CSV')),
                  ],
                  selected: {format},
                  onSelectionChanged: (v) => setState(() => format = v.first),
                ),
              ],
              const SizedBox(height: 20),
              McPrimaryButton(
                label: 'Download',
                isLoading: busy,
                onPressed: () => export(false),
              ),
              TextButton.icon(
                onPressed: () => export(true),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share file'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
