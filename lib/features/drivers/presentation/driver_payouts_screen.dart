import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/driver_providers.dart';

/// Driver Payouts ledger screen (`driver_payment.html` / `driver_payment_history.html`).
class DriverPayoutsScreen extends ConsumerWidget {
  const DriverPayoutsScreen({
    super.key,
    required this.driverId,
    required this.driverName,
  });

  final int driverId;
  final String driverName;

  Future<void> _addPayoutDialog(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<
        ({int amount, DateTime date, String mode, String note})>(
      context: context,
      builder: (ctx) => const _RecordDriverPayoutDialog(),
    );

    if (result != null && context.mounted) {
      await ref.read(driverControllerProvider.notifier).addPayout(
            driverId: driverId,
            amount: result.amount,
            date: Formatters.isoDate(result.date),
            paymentMode: result.mode,
            paymentText: result.note,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ledgerAsync = ref.watch(driverPayoutLedgerProvider(driverId));

    return McScaffold(
      title: '$driverName Payouts',
      actions: [
        IconButton(
          icon: const Icon(Icons.add_circle_outline_rounded,
              color: AppColors.surface),
          onPressed: () => _addPayoutDialog(context, ref),
        ),
      ],
      bottomWidget: ledgerAsync.whenOrNull(
        data: (ledger) => McFabSummaryBar(
          leadingIcon: Icons.payments_rounded,
          totalLabel: 'Entries',
          totalValue: '${ledger.payouts.length}',
          balanceLabel: 'Total Paid',
          balanceValue: Formatters.currency(ledger.totalPaid),
          onAddPressed: () => _addPayoutDialog(context, ref),
        ),
      ),
      body: ledgerAsync.when(
        loading: () => const McLoadingShimmer(itemCount: 4, itemHeight: 72),
        error: (err, _) => McErrorView(
          message: extractErrorMessage(err),
          onRetry: () => ref.invalidate(driverPayoutLedgerProvider(driverId)),
        ),
        data: (ledger) {
          if (ledger.payouts.isEmpty) {
            return McEmptyState(
              icon: Icons.payments_outlined,
              title: 'No payouts recorded',
              subtitle: 'Tap + to record a salary or advance payout.',
              actionLabel: 'Add Payout',
              onAction: () => _addPayoutDialog(context, ref),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: ledger.payouts.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final p = ledger.payouts[index];
              return Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.skyTint,
                    child: Icon(Icons.currency_rupee_rounded,
                        color: AppColors.primaryBlue, size: 18),
                  ),
                  title: Text(Formatters.currency(p.amount)),
                  subtitle: Text(
                    '${p.date ?? ''} • ${p.paymentMode}${p.paymentText.isNotEmpty ? ' • ${p.paymentText}' : ''}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.danger, size: 20),
                    onPressed: () =>
                        ref.read(driverControllerProvider.notifier).deletePayout(
                              driverId: driverId,
                              payoutId: p.id,
                            ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _RecordDriverPayoutDialog extends StatefulWidget {
  const _RecordDriverPayoutDialog();

  @override
  State<_RecordDriverPayoutDialog> createState() =>
      _RecordDriverPayoutDialogState();
}

class _RecordDriverPayoutDialogState extends State<_RecordDriverPayoutDialog> {
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  String _mode = 'Cash';
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Record Driver Payout'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          McDateField(
            selectedDate: _date,
            onDateSelected: (d) => setState(() => _date = d),
          ),
          const SizedBox(height: AppSpacing.sm),
          McTextField(
            controller: _amountCtrl,
            hintText: 'Amount (₹)',
            prefixIcon: Icons.currency_rupee_rounded,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: AppSpacing.sm),
          McDropdownField<String>(
            hintText: 'Payment Mode',
            value: _mode,
            items: const [
              DropdownMenuItem(value: 'Cash', child: Text('Cash')),
              DropdownMenuItem(value: 'Online', child: Text('Online')),
              DropdownMenuItem(value: 'Cheque', child: Text('Cheque')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _mode = v);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          McTextField(
            controller: _noteCtrl,
            hintText: 'Note (optional)',
            prefixIcon: Icons.note_outlined,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final amt = int.tryParse(_amountCtrl.text.trim()) ?? 0;
            if (amt > 0) {
              Navigator.pop(
                context,
                (
                  amount: amt,
                  date: _date,
                  mode: _mode,
                  note: _noteCtrl.text,
                ),
              );
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
