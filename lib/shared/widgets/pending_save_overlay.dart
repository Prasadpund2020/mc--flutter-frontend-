import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/services/pending_save.dart';
import '../../core/utils/formatters.dart';

class PendingSaveOverlay extends ConsumerWidget {
  const PendingSaveOverlay({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(pendingSaveProvider);
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (queue != null) _Notice(key: ObjectKey(queue), queue: queue),
      ],
    );
  }
}

class _Notice extends ConsumerStatefulWidget {
  const _Notice({super.key, required this.queue});
  final PendingSave queue;
  @override
  ConsumerState<_Notice> createState() => _NoticeState();
}

class _NoticeState extends ConsumerState<_Notice> {
  SaveNotice? collapsed;

  @override
  void initState() {
    super.initState();
    widget.queue.recover();
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(l10nProvider).tr;
    final queue = widget.queue;
    return ValueListenableBuilder<SaveNotice?>(
      valueListenable: queue,
      builder: (context, notice, _) {
        if (notice == null) return const SizedBox.shrink();
        final pending = notice.phase == SavePhase.pending;
        final checking = notice.phase == SavePhase.checking;
        final confirmed = notice.phase == SavePhase.confirmed;
        final card = notice.body['card'];
        final payment = notice.body['payment'];
        final entry = card ?? payment;
        if (pending && identical(collapsed, notice)) {
          return SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: FilledButton.icon(
                onPressed: () => setState(() => collapsed = null),
                icon: const Icon(Icons.sync_problem),
                label: Text(tr('save_pending')),
              ),
            ),
          );
        }
        return Stack(
          children: [
            const ModalBarrier(dismissible: false, color: Colors.black54),
            Center(
              child: AlertDialog(
                scrollable: true,
                title: Text(
                  tr(
                    confirmed
                        ? 'save_confirmed'
                        : pending || checking
                        ? 'save_pending'
                        : 'jar_conflict_title',
                  ),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${tr('save_customer')} #${entry['customerId']}   ${entry['date'] ?? ''}",
                    ),
                    if (card != null)
                      Text(
                        "${tr('save_sold')} ${card['purchaseCan']}   ${tr('save_returned')} ${card['emptyCan']}   #${card['productId']}",
                      ),
                    if (payment != null)
                      Text(
                        "${tr('save_payment')} ${Formatters.currency(payment['amount'])}  ${payment['paymentMode'].toString().toUpperCase()}",
                      ),
                    if (payment?['recipient'] == 'vendor')
                      const Text('Customer balance changes only after vendor verification.'),
                    const SizedBox(height: 14),
                    if (checking)
                      const LinearProgressIndicator()
                    else
                      Text(
                        notice.error ??
                            tr(confirmed ? 'save_once' : 'save_explanation'),
                      ),
                  ],
                ),
                actions: [
                  if (pending) ...[
                    TextButton(
                      onPressed: () => setState(() => collapsed = notice),
                      child: Text(tr('save_later')),
                    ),
                    TextButton(
                      onPressed: () => queue.recover(),
                      child: Text(tr('inventory_retry')),
                    ),
                    FilledButton(
                      onPressed: () => queue.recover(retry: true),
                      child: Text(tr('save_retry')),
                    ),
                  ] else if (!checking)
                    TextButton(
                      onPressed: () => queue.value = null,
                      child: Text(
                        MaterialLocalizations.of(context).okButtonLabel,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
