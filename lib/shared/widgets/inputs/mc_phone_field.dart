import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';

/// Mobile input field with `+91` prefix and quick contact/WhatsApp action badge.
class McPhoneField extends StatelessWidget {
  const McPhoneField({
    super.key,
    required this.hintText,
    this.controller,
    this.countryCode = '+91',
    this.validator,
    this.onChanged,
    this.onActionTap,
    this.actionIcon = Icons.contacts_rounded,
    this.actionTooltip = 'Pick from contacts',
  });

  final String hintText;
  final TextEditingController? controller;
  final String countryCode;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onActionTap;
  final IconData actionIcon;
  final String actionTooltip;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.phone,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: validator,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: AppColors.mutedText, fontSize: 14),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.md, right: AppSpacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.phone_outlined, color: AppColors.primaryBlue, size: 20),
              const SizedBox(width: AppSpacing.xs),
              Text(
                countryCode,
                style: const TextStyle(
                  color: AppColors.controlNavy,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Container(
                width: 1,
                height: 20,
                margin: const EdgeInsets.only(left: AppSpacing.sm),
                color: AppColors.border,
              ),
            ],
          ),
        ),
        suffixIcon: onActionTap != null
            ? Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xs),
                child: IconButton(
                  tooltip: actionTooltip,
                  onPressed: onActionTap,
                  icon: CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.whatsappGreen.withValues(alpha: 0.14),
                    child: Icon(
                      actionIcon,
                      size: 16,
                      color: AppColors.whatsappGreen,
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
