import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/launcher_service.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/settings_providers.dart';

/// How to Use / Video Tutorials screen replacing `tutorial.html`.
class TutorialsScreen extends ConsumerStatefulWidget {
  const TutorialsScreen({super.key});

  @override
  ConsumerState<TutorialsScreen> createState() => _TutorialsScreenState();
}

class _TutorialsScreenState extends ConsumerState<TutorialsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final tutorialsAsync = ref.watch(tutorialsProvider);

    return McScaffold(
      title: l10n.tr('how_to_use_024', defaultValue: 'How to Use'),
      enableDrawer: true,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: McTextField(
              hintText: 'Search Your Question',
              prefixIcon: Icons.search_rounded,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: tutorialsAsync.when(
              loading: () => const McLoadingShimmer(itemCount: 5, itemHeight: 86),
              error: (err, _) => McErrorView(
                message: extractErrorMessage(err),
                onRetry: () => ref.invalidate(tutorialsProvider),
              ),
              data: (items) {
                final filtered = _query.isEmpty
                    ? items
                    : items
                        .where((t) => t.title.toLowerCase().contains(_query))
                        .toList();

                if (filtered.isEmpty) {
                  return const McEmptyState(
                    icon: Icons.ondemand_video_rounded,
                    title: 'No tutorials found',
                    subtitle: 'Try another search keyword.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(AppSpacing.md),
                        leading: Container(
                          width: 56,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.skyTint,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusSm),
                          ),
                          child: const Icon(
                            Icons.play_circle_fill_rounded,
                            color: AppColors.primaryBlue,
                            size: 30,
                          ),
                        ),
                        title: Text(
                          item.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        trailing: const Icon(
                          Icons.open_in_new_rounded,
                          color: AppColors.mutedText,
                          size: 20,
                        ),
                        onTap: () => ref
                            .read(launcherServiceProvider)
                            .openExternalUrl(item.youtubeUrl),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
