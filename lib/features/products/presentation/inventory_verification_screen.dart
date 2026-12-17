import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/layouts/mc_wave_header.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_client.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/product_providers.dart';

const inventoryPath = '/verify-inventory';
const _endpoint = '/vendor/inventory/verification';

final inventoryVerificationProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final session = ref.watch(
    sessionProvider.select(
      (s) => (authenticated: s.isAuthenticated, role: s.role, id: s.user?.id),
    ),
  );
  if (!session.authenticated || session.role == AppUserRole.customer) return {};
  final response = await ref
      .watch(apiClientProvider)
      .get(_endpoint, parser: (raw) => raw as Map<String, dynamic>);
  return response.data;
});

class InventoryVerificationScreen extends ConsumerWidget {
  const InventoryVerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(l10nProvider).tr;
    final status = ref.watch(inventoryVerificationProvider);
    final driver = ref.watch(sessionProvider).role == AppUserRole.driver;
    final items = (status.value?['products'] as List?) ?? const [];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: IgnorePointer(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  McWaveAppBar(
                    title: tr('inventory_dashboard'),
                    leading: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(
                        Icons.dashboard_outlined,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      ref.watch(sessionProvider).displayName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (!driver) ...[
                    ListTile(
                      leading: const Icon(Icons.inventory_2_outlined),
                      title: Text(tr('inventory_products')),
                      trailing: Text('${items.length}'),
                    ),
                    for (final item in items.take(12))
                      Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 5,
                        ),
                        child: ListTile(
                          title: Text('${item["name"]} ${item["unit"]}'),
                          subtitle: Text(
                            '${tr('inventory_saved')}: ${item["recorded"]}',
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const ModalBarrier(dismissible: false, color: Color(0x82071B33)),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Material(
                    color: Colors.white,
                    elevation: 12,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 5,
                          decoration: const BoxDecoration(
                            gradient: AppColors.headerGradient,
                          ),
                        ),
                        Flexible(
                          child: status.when(
                            skipLoadingOnRefresh: false,
                            loading: () => const Padding(
                              padding: EdgeInsets.all(32),
                              child: CircularProgressIndicator(),
                            ),
                            error: (error, _) =>
                                _retry(ref, extractErrorMessage(error)),
                            data: (data) {
                              if (data['verified'] == true) {
                                return const SizedBox.shrink();
                              }
                              if (driver) {
                                return _retry(ref, tr('inventory_driver'));
                              }
                              if (data['products'] is! List) {
                                return _retry(ref, tr('inventory_load'));
                              }
                              return _CountForm(
                                key: ObjectKey(data),
                                data: data,
                              );
                            },
                          ),
                        ),
                        TextButton(
                          onPressed: () => ref
                              .read(authControllerProvider.notifier)
                              .logout(),
                          child: Text(tr('inventory_logout')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _retry(WidgetRef ref, String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          FilledButton(
            onPressed: () => ref.invalidate(inventoryVerificationProvider),
            child: Text(ref.watch(l10nProvider).tr('inventory_retry')),
          ),
        ],
      ),
    ),
  );
}

class _CountForm extends ConsumerStatefulWidget {
  const _CountForm({super.key, required this.data});
  final Map<String, dynamic> data;
  @override
  ConsumerState<_CountForm> createState() => _CountFormState();
}

class _CountFormState extends ConsumerState<_CountForm> {
  late final rows = (widget.data['products'] as List)
      .cast<Map<String, dynamic>>();
  late final counts = [
    for (final row in rows)
      TextEditingController(
        text: switch (row['recorded']) {
          int n when n >= 0 && n <= 2147483647 => n.toString(),
          _ => '',
        },
      ),
  ];
  bool confirmed = false;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    for (final c in counts) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !confirmed) return;
    final products = <Map<String, dynamic>>[];
    for (final (i, row) in rows.indexed) {
      final input = counts[i].text;
      final actual = RegExp(r'^[0-9]+$').hasMatch(input)
          ? int.tryParse(input)
          : null;
      if (actual == null || actual < 0 || actual > 2147483647) {
        setState(
          () => error = ref
              .read(l10nProvider)
              .tr('inventory_invalid')
              .replaceAll('{item}', '${row["name"]} ${row["unit"]}'),
        );
        return;
      }
      products.add({
        'id': row['id'],
        'recorded': row['recorded'],
        'actual': actual,
      });
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .post(
            _endpoint,
            data: {'confirmed': true, 'products': products},
            parser: (raw) => raw,
          );
      if (!mounted) return;
      ref.invalidate(productsListProvider);
      ref.invalidate(productStockHistoryProvider);
      ref.invalidate(inventoryVerificationProvider);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = extractErrorMessage(e);
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(l10nProvider).tr;
    return AbsorbPointer(
      absorbing: saving,
      child: ListView(
        shrinkWrap: true,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.skyTint,
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('inventory_title'),
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(rows.isEmpty ? tr('inventory_empty') : tr('inventory_guide')),
          if (rows.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              tr('inventory_note'),
              style: const TextStyle(color: AppColors.slate, fontSize: 13),
            ),
            const SizedBox(height: 18),
            DefaultTextStyle(
              style: const TextStyle(
                color: AppColors.slate,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              child: Row(
                children: [
                  Expanded(child: Text(tr('inventory_product'))),
                  SizedBox(
                    width: 100,
                    child: Text(
                      tr('inventory_actual'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
          for (final (i, row) in rows.indexed) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${row["name"]} ${row["unit"]}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.controlNavy,
                          ),
                        ),
                        if (row['status'] == 'suspend')
                          Text(
                            tr('inventory_paused'),
                            style: const TextStyle(
                              color: AppColors.slate,
                              fontSize: 12,
                            ),
                          ),
                        const SizedBox(height: 3),
                        Text(
                          '${tr('inventory_saved')}: ${row["recorded"]}',
                          style: TextStyle(
                            fontSize: 13,
                            color: (row['recorded'] ?? 0) < 0
                                ? AppColors.danger
                                : AppColors.slate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 100,
                    child: Semantics(
                      label:
                          '${tr('inventory_actual')} ${row["name"]} ${row["unit"]}',
                      child: TextField(
                        controller: counts[i],
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        textInputAction: i + 1 == rows.length
                            ? TextInputAction.done
                            : TextInputAction.next,

                        onChanged: (_) {
                          if (confirmed || error != null) {
                            setState(() {
                              confirmed = false;
                              error = null;
                            });
                          }
                        },
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.skyTint,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 6,
                          ),
                          hintText: tr('inventory_qty'),
                          hintStyle: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontWeight: FontWeight.w400,
                          ),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: confirmed,
            onChanged: (value) => setState(() => confirmed = value == true),
            title: Text(
              rows.isEmpty
                  ? tr('inventory_understand')
                  : tr('inventory_confirm'),
            ),
          ),
          if (error != null) ...[
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            TextButton(
              onPressed: () => ref.invalidate(inventoryVerificationProvider),
              child: Text(tr('inventory_reload')),
            ),
          ],
          FilledButton(
            onPressed: confirmed && !saving ? save : null,
            child: Text(
              saving ? tr('inventory_saving') : tr('inventory_submit'),
            ),
          ),
        ],
      ),
    );
  }
}
