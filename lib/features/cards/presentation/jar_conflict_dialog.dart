import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_exception.dart';

bool showJarConflict(BuildContext context, WidgetRef ref, Object? error) {
  if (error is! ApiException) return false;
  final details = error.details;
  if (details is! Map || details['code'] != 'JAR_RETURN_CONFLICT') return false;
  final l10n = ref.read(l10nProvider);
  final date = DateTime.tryParse(details['date'].toString());
  final message = l10n
      .tr('jar_conflict_message', defaultValue: error.message)
      .replaceAll(
        '{date}',
        date == null
            ? details['date'].toString()
            : DateFormat('dd/MM/yyyy').format(date),
      )
      .replaceAll('{available}', details['available'].toString())
      .replaceAll('{returned}', details['returned'].toString());
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(
        l10n.tr('jar_conflict_title', defaultValue: 'Change not saved'),
      ),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
        ),
      ],
    ),
  );
  return true;
}
