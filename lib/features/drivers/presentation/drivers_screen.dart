import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/contact_picker_service.dart';
import '../../../core/services/launcher_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/driver_models.dart';
import '../providers/driver_providers.dart';

/// Drivers list, CRUD, Active/Suspend & Uncollected Cash screen (`driver.html`).
class DriversScreen extends ConsumerStatefulWidget {
  const DriversScreen({super.key});

  @override
  ConsumerState<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends ConsumerState<DriversScreen> {
  String _search = '';

  Future<void> _showDriverForm({DriverItem? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.contact ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final passCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xl,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Add New Driver' : 'Edit Driver',
                  style: Theme.of(ctx).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                McPhoneField(
                  controller: phoneCtrl,
                  hintText: 'Mobile Number',
                  validator: Validators.phone,
                  onActionTap: () async {
                    final picked =
                        await ref.read(contactPickerServiceProvider).pickContact();
                    if (picked != null) {
                      if (picked.phoneDigits.isNotEmpty) {
                        phoneCtrl.text = picked.phoneDigits;
                      }
                      if (nameCtrl.text.trim().isEmpty && picked.name.isNotEmpty) {
                        nameCtrl.text = picked.name;
                      }
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                McTextField(
                  controller: nameCtrl,
                  hintText: 'Driver Name',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (v) =>
                      Validators.requiredField(v, label: 'Driver name'),
                ),
                const SizedBox(height: AppSpacing.md),
                McTextField(
                  controller: emailCtrl,
                  hintText: 'Email (optional)',
                  prefixIcon: Icons.email_outlined,
                ),
                const SizedBox(height: AppSpacing.md),
                McTextField(
                  controller: addressCtrl,
                  hintText: 'Address (optional)',
                  prefixIcon: Icons.home_outlined,
                ),
                if (existing == null) ...[
                  const SizedBox(height: AppSpacing.md),
                  McTextField(
                    controller: passCtrl,
                    hintText: 'Password (leave blank to auto-generate)',
                    prefixIcon: Icons.lock_outline_rounded,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                McPrimaryButton(
                  label: existing == null ? 'Submit' : 'Update',
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.pop(ctx, true);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      final ctrl = ref.read(driverControllerProvider.notifier);
      if (existing == null) {
        final created = await ctrl.createDriver(
          name: nameCtrl.text,
          contact: phoneCtrl.text,
          email: emailCtrl.text,
          address: addressCtrl.text,
          password: passCtrl.text,
        );
        if (mounted && created != null) {
          if (created.temporaryPassword != null) {
            await showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Driver Added'),
                content: Text(
                  'Driver "${created.name}" created.\nTemporary Login PIN: ${created.temporaryPassword}',
                ),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          } else {
            McToast.showSuccess(context, 'Driver added');
          }
        } else if (mounted) {
          final err = ref.read(driverControllerProvider).error;
          if (err != null) {
            await McToast.showPlanAwareError(
              context,
              error: err,
              message: extractErrorMessage(err),
            );
          }
        }
      } else {
        final ok = await ctrl.updateDriver(
          existing.id,
          name: nameCtrl.text,
          contact: phoneCtrl.text,
          email: emailCtrl.text,
          address: addressCtrl.text,
        );
        if (mounted) {
          if (ok) {
            McToast.showSuccess(context, 'Driver updated');
          } else {
            final err = ref.read(driverControllerProvider).error;
            if (err != null) {
              McToast.showError(context, extractErrorMessage(err));
            }
          }
        }
      }
    }

    nameCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    addressCtrl.dispose();
    passCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final driversAsync = ref.watch(driversListProvider);
    final launcher = ref.read(launcherServiceProvider);

    return McScaffold(
      title: l10n.tr('drivers_004', defaultValue: 'Drivers'),
      enableDrawer: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.person_add_alt_1_rounded,
              color: AppColors.surface),
          onPressed: () => _showDriverForm(),
        ),
      ],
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
              hintText: l10n.tr(
                'search_by_driver_name_089',
                defaultValue: 'Search by driver name',
              ),
              prefixIcon: Icons.search_rounded,
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: driversAsync.when(
              loading: () => const McLoadingShimmer(itemCount: 4, itemHeight: 92),
              error: (err, _) => McErrorView(
                message: extractErrorMessage(err),
                onRetry: () => ref.invalidate(driversListProvider),
              ),
              data: (drivers) {
                final filtered = _search.isEmpty
                    ? drivers
                    : drivers
                        .where((d) => d.name.toLowerCase().contains(_search))
                        .toList();

                if (filtered.isEmpty) {
                  return McEmptyState(
                    icon: Icons.local_shipping_outlined,
                    title: 'No drivers found',
                    subtitle: 'Add drivers to track deliveries and collections.',
                    actionLabel: 'Add Driver',
                    onAction: () => _showDriverForm(),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final d = filtered[index];
                    return Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.skyTint,
                                  child: Text(
                                    Formatters.initials(d.name),
                                    style: const TextStyle(
                                      color: AppColors.primaryBlue,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        d.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      Text(
                                        Formatters.indianPhone(d.contact),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                McStatusBadge(
                                  label: d.isActive ? 'Active' : 'Suspended',
                                  tone: d.isActive
                                      ? McBadgeTone.active
                                      : McBadgeTone.suspended,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Text(
                                  'Uncollected: ${Formatters.currency(d.uncollectedAmount)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.controlNavy,
                                    fontSize: 13,
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'Call',
                                  icon: const Icon(Icons.phone_outlined,
                                      size: 20, color: AppColors.primaryBlue),
                                  onPressed: () => launcher.callPhone(d.contact),
                                ),
                                IconButton(
                                  tooltip: 'Payouts',
                                  icon: const Icon(
                                    Icons.payments_outlined,
                                    size: 20,
                                    color: AppColors.primaryBlue,
                                  ),
                                  onPressed: () => context.push(
                                    '${RouteNames.driverPayoutsPath}?id=${d.id}&name=${Uri.encodeComponent(d.name)}',
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit',
                                  icon: const Icon(Icons.edit_outlined, size: 20),
                                  onPressed: () => _showDriverForm(existing: d),
                                ),
                              ],
                            ),
                          ],
                        ),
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
