import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/config/app_constants.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/services/launcher_service.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/data/models/auth_models.dart';
import '../../auth/data/models/geo_models.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/settings_providers.dart';

/// Subscription Plans, Usage Quotas & Upgrade/Renew screen replacing `renew.html`.
class SubscriptionPlansScreen extends ConsumerStatefulWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  ConsumerState<SubscriptionPlansScreen> createState() =>
      _SubscriptionPlansScreenState();
}

class _SubscriptionPlansScreenState
    extends ConsumerState<SubscriptionPlansScreen> {
  bool _annualBilling = false;
  int? _selectedPlanId;

  @override
  Widget build(BuildContext context) {
    final usageAsync = ref.watch(vendorUsageDetailProvider);
    final profileAsync = ref.watch(vendorProfileProvider);
    final vendorCountry = profileAsync.value?.countryName;
    final resolvedCountry =
        (vendorCountry != null && vendorCountry.trim().isNotEmpty)
            ? vendorCountry.trim()
            : 'India';
    final plansAsync = ref.watch(plansByCountryProvider(resolvedCountry));
    final textTheme = Theme.of(context).textTheme;

    return McScaffold(
      title: 'Subscription & Plans',
      enableDrawer: true,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          usageAsync.when(
            loading: () => const McLoadingShimmer(itemCount: 1, itemHeight: 150),
            error: (err, _) => McErrorView(
              message: extractErrorMessage(err),
              onRetry: () => ref.invalidate(vendorUsageDetailProvider),
            ),
            data: (usage) => _CurrentPlanCard(usage: usage),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Choose a Plan', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Upgrade or renew your Monthly Cards subscription.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          McSegmentedTabs(
            tabs: const ['Monthly Billing', 'Annual Billing'],
            selectedIndex: _annualBilling ? 1 : 0,
            onChanged: (idx) => setState(() => _annualBilling = idx == 1),
          ),
          const SizedBox(height: AppSpacing.md),
          plansAsync.when(
            loading: () => const McLoadingShimmer(itemCount: 3, itemHeight: 84),
            error: (err, _) => McErrorView(
              message: extractErrorMessage(err),
              onRetry: () =>
                  ref.invalidate(plansByCountryProvider(resolvedCountry)),
            ),
            data: (plans) {
              final paidPlans = plans.where((p) => !p.isFree).toList();
              final displayPlans = paidPlans.isNotEmpty ? paidPlans : plans;
              if (_selectedPlanId == null && displayPlans.isNotEmpty) {
                _selectedPlanId = displayPlans.first.id;
              }
              final selectedPlan = displayPlans
                  .where((p) => p.id == _selectedPlanId)
                  .firstOrNull;

              return Column(
                children: [
                  ...displayPlans.map((plan) {
                    final selected = plan.id == _selectedPlanId;
                    final price =
                        _annualBilling ? plan.annualPrice : plan.monthlyPrice;
                    final suffix = _annualBilling ? '/year' : '/month';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: InkWell(
                        onTap: () => setState(() => _selectedPlanId = plan.id),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.skyTint : AppColors.surface,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primaryBlue
                                  : AppColors.border,
                              width: selected ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: selected
                                    ? AppColors.primaryBlue
                                    : AppColors.mutedText,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(plan.name, style: textTheme.titleMedium),
                                    Text(
                                      '${plan.customerLimit} Regular • ${plan.eventCustomerLimit} Event • ${plan.driverLimit} Drivers',
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '₹$price$suffix',
                                style: AppTypography.numeric(
                                  fontSize: 16,
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: AppSpacing.md),
                  if (selectedPlan != null)
                    McPrimaryButton(
                      label: 'Pay Now (₹${_annualBilling ? selectedPlan.annualPrice : selectedPlan.monthlyPrice})',
                      icon: Icons.workspace_premium_rounded,
                      onPressed: () => _showUpgradeSheet(context, selectedPlan),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _showUpgradeSheet(BuildContext context, SubscriptionPlan plan) {
    final amount = _annualBilling ? plan.annualPrice : plan.monthlyPrice;
    final cycle = _annualBilling ? 'Annual' : 'Monthly';
    final launcher = ref.read(launcherServiceProvider);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Confirm ${plan.name} ($cycle) — ₹$amount',
                style: Theme.of(ctx).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'After payment, share your receipt via WhatsApp (${AppConstants.supportPhone}) or email (sanjay@creatoactive.com) for instant activation.',
                style: Theme.of(ctx).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: McSecondaryButton(
                      label: 'WhatsApp',
                      icon: Icons.chat_outlined,
                      softFill: true,
                      onPressed: () => launcher.openWhatsApp(
                        phoneDigits: '919767713692',
                        message:
                            'Hi, I want to activate the ${plan.name} ($cycle - ₹$amount) Monthly Cards plan.',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: McSecondaryButton(
                      label: 'Call Us',
                      icon: Icons.phone_rounded,
                      onPressed: () => launcher.callPhone(AppConstants.supportPhone),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrentPlanCard extends StatelessWidget {
  const _CurrentPlanCard({required this.usage});

  final VendorUsageSummary usage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.primaryBlue,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Current Plan: ${usage.subscriptionType}',
                    style: textTheme.titleMedium,
                  ),
                ),
                McStatusBadge(
                  label: usage.isExpired
                      ? 'Expired'
                      : '${usage.daysRemaining} days left',
                  tone: usage.isExpired ? McBadgeTone.suspended : McBadgeTone.active,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Active Usage: ${usage.totalCustomersUsed} Customers • ${usage.driversUsed} Drivers • ${usage.routesUsed} Routes',
              style: textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
