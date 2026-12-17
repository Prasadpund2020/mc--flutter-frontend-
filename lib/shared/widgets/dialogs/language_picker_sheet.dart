import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';

/// Bottom sheet allowing the user to switch across the 7 supported languages.
class LanguagePickerSheet extends ConsumerWidget {
  const LanguagePickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
      ),
      builder: (_) => const LanguagePickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localeState = ref.watch(localeProvider);
    final currentCode = localeState.locale.languageCode;
    final l10n = localeState.l10n;
    final textTheme = Theme.of(context).textTheme;

    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.82;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  const Icon(Icons.translate_rounded, color: AppColors.primaryBlue),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.tr('choose_language', defaultValue: 'Choose Language'),
                      style: textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: Scrollbar(
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var index = 0;
                            index < kSupportedLanguages.length;
                            index++) ...[
                          if (index > 0) const SizedBox(height: AppSpacing.xs),
                          Builder(
                            builder: (context) {
                              final lang = kSupportedLanguages[index];
                              final selected = lang.code == currentCode;
                              return ListTile(
                                dense: true,
                                shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.primaryBlue
                                      : AppColors.border,
                                ),
                              ),
                              tileColor:
                                  selected ? AppColors.skyTint : AppColors.surface,
                              title: Text(
                                lang.nativeName,
                                style: textTheme.titleMedium?.copyWith(
                                  color: selected
                                      ? AppColors.primaryBlue
                                      : AppColors.controlNavy,
                                ),
                              ),
                              subtitle: lang.nativeName != lang.englishName
                                  ? Text(lang.englishName,
                                      style: textTheme.bodyMedium)
                                  : null,
                              trailing: selected
                                  ? const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.primaryBlue,
                                    )
                                  : null,
                              onTap: () async {
                                await ref
                                    .read(localeProvider.notifier)
                                    .setLanguage(lang.code);
                                if (context.mounted) Navigator.pop(context);
                              },
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthLanguageChip extends ConsumerWidget {
  const AuthLanguageChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    return ActionChip(
      tooltip: l10n.tr('change_language', defaultValue: 'Change Language'),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      avatar: const Icon(
        Icons.translate_rounded,
        size: 16,
        color: AppColors.primaryBlue,
      ),
      label: Text(
        l10n.languageCode.toUpperCase(),
        style: const TextStyle(
          color: AppColors.controlNavy,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
      backgroundColor: AppColors.surface.withValues(alpha: 0.94),
      side: BorderSide.none,
      onPressed: () => LanguagePickerSheet.show(context),
    );
  }
}
