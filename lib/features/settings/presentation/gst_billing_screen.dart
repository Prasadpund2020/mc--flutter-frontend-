import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../cards/providers/card_providers.dart';
import '../providers/settings_providers.dart';

const _path = '/vendor/settings/gst';

class GstBillingScreen extends ConsumerStatefulWidget {
  const GstBillingScreen({super.key});
  @override
  ConsumerState<GstBillingScreen> createState() => _GstBillingState();
}

class _GstBillingState extends ConsumerState<GstBillingScreen> {
  final _gstin = TextEditingController();
  final _rate = TextEditingController();
  Map<String, dynamic>? original;
  bool enabled = false;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _gstin.dispose();
    _rate.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final response = await ref
          .read(apiClientProvider)
          .get<Map<String, dynamic>>(
            _path,
            parser: (data) => data as Map<String, dynamic>,
          );
      if (!mounted) return;
      original = response.data;
      enabled = original!['percent'] > 0;
      _gstin.text = original!['gstin'];
      _rate.text = enabled ? original!['percent'].toString() : '';
    } catch (e) {
      if (mounted) error = extractErrorMessage(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save() async {
    final percent = enabled ? num.tryParse(_rate.text.trim()) : 0;
    final id = _gstin.text.trim().toUpperCase();
    if (enabled &&
        !RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$')
            .hasMatch(id)) {
      setState(() => error = 'Enter your 15-character GSTIN.');
      return;
    }
    if (percent == null ||
        !percent.isFinite ||
        percent > 100 ||
        (enabled && percent <= 0) ||
        (percent * 100).round() / 100 != percent) {
      setState(
        () => error =
            'Enter the applicable percentage with up to two decimal places.',
      );
      return;
    }
    final today = original!['today'] as String;
    final action = !enabled
        ? 'Disable GST'
        : original!['percent'] == 0
        ? 'Enable GST'
        : 'Update GST';
    final example = 100 + (percent * 50).round() / 50;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('$action Billing?'),
        scrollable: true,
        content: Text(
          enabled
              ? '$percent% GST will be added to new sales dated ${Formatters.displayDate(DateTime.parse(today))} or later.\n\nA product priced at ${Formatters.currency(100)} will cost ${Formatters.currency(example)}.\n\nExisting sales, payments and balances will stay unchanged.\n\nConfirm that all products use this rate and all sales are local (CGST + SGST).'
              : 'New sales dated $today or later will have no GST. Existing sales and payments will stay unchanged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .post(
            _path,
            data: {
              'revision': original!['id'],
              'today': today,
              'percent': percent,
              'gstin': id,
              'confirmed': true,
            },
            parser: (data) => data,
          );
      if (!mounted) return;
      ref.invalidate(vendorProfileProvider);
      ref.invalidate(cardPreviewProvider);
      McToast.showSuccess(context, 'GST billing settings saved');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = extractErrorMessage(e);
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rate = num.tryParse(_rate.text.trim());
    return Scaffold(
      appBar: AppBar(title: const Text('GST Billing')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (busy) const LinearProgressIndicator(),
          if (original != null) ...[
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Add GST to selling prices'),
              subtitle: const Text(
                'One rate for all products. Local sales only.',
              ),
              value: enabled,
              onChanged: busy ? null : (v) => setState(() => enabled = v),
            ),
            if (enabled) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _gstin,
                enabled: !busy && original!['percent'] == 0,
                textCapitalization: TextCapitalization.characters,
                maxLength: 15,
                decoration: const InputDecoration(labelText: 'Vendor GSTIN'),
              ),
              TextField(
                controller: _rate,
                enabled: !busy,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'GST rate',
                  suffixText: '%',
                ),
              ),
              if (rate != null && rate > 0 && rate <= 100)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${Formatters.currency(100)} + GST'),
                  trailing: Text(
                    Formatters.currency(100 + (rate * 50).round() / 50),
                  ),
                ),
            ],
            const SizedBox(height: 16),
            const Text(
              'GST is calculated once on each sale. Collecting a payment never adds tax again. Backdated entries use the rate for their delivery date.',
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: busy ? null : _save,
              child: const Text('Save settings'),
            ),
          ],
          if (error != null) ...[
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            TextButton(onPressed: _load, child: const Text('Reload settings')),
          ],
        ],
      ),
    );
  }
}
