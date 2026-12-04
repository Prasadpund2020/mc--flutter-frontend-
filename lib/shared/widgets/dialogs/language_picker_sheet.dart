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

    return SafeArea(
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
                Text(
                  l10n.tr('choose_language', defaultValue: 'Choose Language'),
                  style: textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: kSupportedLanguages.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
                itemBuilder: (context, index) {
                  final lang = kSupportedLanguages[index];
                  final selected = lang.code == currentCode;
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      side: BorderSide(
                        color: selected ? AppColors.primaryBlue : AppColors.border,
                      ),
                    ),
                    tileColor: selected ? AppColors.skyTint : AppColors.surface,
                    title: Text(
                      lang.nativeName,
                      style: textTheme.titleMedium?.copyWith(
                        color: selected
                            ? AppColors.primaryBlue
                            : AppColors.controlNavy,
                      ),
                    ),
                    subtitle: lang.nativeName != lang.englishName
                        ? Text(lang.englishName, style: textTheme.bodyMedium)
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
            ),
          ],
        ),
      ),
    );
  }
}
