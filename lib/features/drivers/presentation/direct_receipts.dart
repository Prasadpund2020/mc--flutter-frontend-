import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/data_changes.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/driver_models.dart';
import '../data/repositories/driver_repository.dart';

final directReceiptsProvider = FutureProvider.autoDispose<List<DirectReceipt>>((
  ref,
) {
  watchChanges(ref, const [Change.payment, Change.delivery, Change.driver]);
  return ref.watch(driverRepositoryProvider).directReceipts();
});

class DirectReceiptsButton extends ConsumerWidget {
  const DirectReceiptsButton({
    super.key,
    this.driverId,
    this.canReview = false,
  });
  final int? driverId;
  final bool canReview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(directReceiptsProvider);
    final pending = (result.value ?? const <DirectReceipt>[]).where(
      (r) => r.pending && (driverId == null || driverId == r.driverId),
    );
    final total = pending.fold<num>(0, (sum, r) => sum + r.amount);
    return TextButton.icon(
      icon: const Icon(Icons.fact_check_outlined),
      label: Text(
        result.hasError
            ? 'Could not load direct payments. Retry'
            : pending.isEmpty
            ? 'Direct vendor payments'
            : 'Awaiting verification (${pending.length}) · ${Formatters.currency(total)}',
      ),
      onPressed: () {
        ref.invalidate(directReceiptsProvider);
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (_) => FractionallySizedBox(
            heightFactor: 0.85,
            child: _Queue(driverId: driverId, canReview: canReview),
          ),
        );
      },
    );
  }
}

class _Queue extends ConsumerStatefulWidget {
  const _Queue({required this.driverId, required this.canReview});
  final int? driverId;
  final bool canReview;
  @override
  ConsumerState<_Queue> createState() => _QueueState();
}

class _QueueState extends ConsumerState<_Queue> {
  bool busy = false;

  Future<void> decide(DirectReceipt row, bool verify) async {
    if (busy) return;
    final action = verify ? 'Confirm receipt' : 'Reject payment';
    final guidance = verify
        ? 'Check your bank or cheque records first. Confirm only if received and not already entered. This credits the customer once.'
        : 'The customer balance will stay unchanged. Any delivery will remain saved.';
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(action),
        content: Text(
          '${row.customer} · ${Formatters.currency(row.amount)} · ${row.mode}\n'
          '${row.reference}\n\n$guidance',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (!mounted || yes != true || busy) return;
    setState(() => busy = true);
    try {
      await ref.read(driverRepositoryProvider).decideReceipt(row.id, verify);
      if (mounted) {
        McToast.showSuccess(
          context,
          verify ? 'Payment verified' : 'Payment rejected',
        );
      }
    } catch (error) {
      if (mounted) McToast.showError(context, extractErrorMessage(error));
    } finally {
      if (mounted) {
        ref.invalidate(changeProvider(Change.payment));
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final queue = ref.watch(directReceiptsProvider);
    return PopScope(
      canPop: !busy,
      child: Column(
        children: [
          Text(
            'Direct vendor payments',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Pending payments do not reduce customer dues. Reviewed payments are shown for 7 days.',
            ),
          ),
          if (busy || queue.isLoading) const LinearProgressIndicator(),
          Expanded(
            child: queue.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(directReceiptsProvider),
                  child: Text('${extractErrorMessage(error)} · Retry'),
                ),
              ),
              data: (data) {
                final rows = data
                    .where(
                      (r) =>
                          widget.driverId == null ||
                          widget.driverId == r.driverId,
                    )
                    .toList();
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(directReceiptsProvider);
                    try {
                      await ref.read(directReceiptsProvider.future);
                    } catch (_) {
                      // The provider renders the retry action.
                    }
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    itemCount: rows.isEmpty ? 1 : rows.length,
                    itemBuilder: (_, i) {
                      if (rows.isEmpty) {
                        return const Center(
                          child: Text('No direct payments to show.'),
                        );
                      }
                      final row = rows[i];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${row.customer} · ${Formatters.currency(row.amount)}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text('${row.driver} · ${row.mode} · #${row.id}'),
                              Text(row.when),
                              if (row.reference.isNotEmpty) Text(row.reference),
                              if (row.pending && widget.canReview)
                                Wrap(
                                  spacing: 12,
                                  children: [
                                    OutlinedButton(
                                      onPressed: busy
                                          ? null
                                          : () => decide(row, false),
                                      child: const Text('Reject'),
                                    ),
                                    FilledButton(
                                      onPressed: busy
                                          ? null
                                          : () => decide(row, true),
                                      child: const Text('Verify receipt'),
                                    ),
                                  ],
                                )
                              else
                                Text(
                                  row.status.toUpperCase(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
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
