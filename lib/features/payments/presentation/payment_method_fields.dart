import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../shared/widgets/mc_widgets.dart';

class PaymentMethodFields extends StatelessWidget {
  const PaymentMethodFields({
    super.key,
    required this.mode,
    required this.noteController,
    required this.onChanged,
    this.recipient,
    this.onRecipient,
  });

  static const _modes = ['cash', 'online', 'upi', 'cheque'];
  final String? recipient;
  final ValueChanged<String>? onRecipient;
  final String mode;
  final TextEditingController noteController;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment Mode',
          style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.slate),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final option in _modes)
              ChoiceChip(
                label: Text(option.toUpperCase()),
                selected: mode == option,
                onSelected: (_) {
                  final note = noteController.text.trim().toLowerCase();
                  if (note.isEmpty || _modes.contains(note)) {
                    noteController.text = option == 'upi'
                        ? 'UPI'
                        : option[0].toUpperCase() + option.substring(1);
                  }
                  onChanged(option);
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (onRecipient != null && mode != 'cash') ...[
          const Text(
            'Who received the payment?',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final choice in ['vendor', 'driver'])
                ChoiceChip(
                  label: Text(
                    choice == 'vendor' ? 'Vendor directly' : 'Me (driver)',
                  ),
                  selected: recipient == choice,
                  onSelected: (_) => onRecipient!(choice),
                ),
            ],
          ),
          if (recipient != null)
            Text(
              recipient == 'vendor'
                  ? 'The vendor must confirm receipt before the customer balance changes.'
                  : 'Hand this payment over to the vendor.',
            ),
          const SizedBox(height: AppSpacing.sm),
        ],
        McTextField(
          labelText: 'Note / Reference',
          hintText: 'Cash / UPI Ref / Cheque No.',
          prefixIcon: Icons.notes_rounded,
          controller: noteController,
          inputFormatters: [LengthLimitingTextInputFormatter(100)],
        ),
      ],
    );
  }
}
