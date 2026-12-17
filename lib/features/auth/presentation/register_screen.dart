import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/config/app_constants.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/launcher_service.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../data/models/geo_models.dart';
import '../data/repositories/auth_repository.dart';
import '../providers/auth_providers.dart';

/// Vendor Create Account screen matching Proposed UI Image 2 (Right) + Select Plan step.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _refNoController = TextEditingController();

  CountryItem? _selectedCountry;
  StateItem? _selectedState;
  CityItem? _selectedCity;

  bool _stepSelectPlan = false;
  bool _annualBilling = false;
  SubscriptionPlan? _selectedPlan;

  String? _phoneTakenError;
  String? _emailTakenError;
  Timer? _phoneDebounce;
  Timer? _emailDebounce;

  @override
  void dispose() {
    _phoneDebounce?.cancel();
    _emailDebounce?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _refNoController.dispose();
    super.dispose();
  }

  void _checkPhoneUnique(String value) {
    _phoneDebounce?.cancel();
    setState(() => _phoneTakenError = null);
    if (Validators.phone(value) != null) return;
    _phoneDebounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final available = await ref.read(authRepositoryProvider).checkAvailability(
              target: AppUserRole.vendor,
              field: 'contact',
              value: value.trim(),
            );
        if (mounted && !available) {
          setState(() => _phoneTakenError = 'Contact number already registered');
        }
      } catch (_) {}
    });
  }

  void _checkEmailUnique(String value) {
    _emailDebounce?.cancel();
    setState(() => _emailTakenError = null);
    if (Validators.email(value) != null) return;
    _emailDebounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final available = await ref.read(authRepositoryProvider).checkAvailability(
              target: AppUserRole.vendor,
              field: 'email',
              value: value.trim(),
            );
        if (mounted && !available) {
          setState(() => _emailTakenError = 'Email already registered');
        }
      } catch (_) {}
    });
  }

  Future<void> _onSignupPressed() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedCountry == null) {
      McToast.showError(context, 'Please select your country');
      return;
    }
    if (_phoneTakenError != null || _emailTakenError != null) {
      McToast.showError(context, _phoneTakenError ?? _emailTakenError!);
      return;
    }

    await _submitRegistration();
  }

  Future<void> _submitRegistration() async {
    final ok = await ref.read(authControllerProvider.notifier).registerVendor(
          name: _nameController.text,
          email: _emailController.text,
          contact: _phoneController.text,
          password: _passwordController.text,
          contactCode: _selectedCountry?.phonecode ?? 91,
          countryId: _selectedCountry?.id,
          stateId: _selectedState?.id,
          cityId: _selectedCity?.id,
          professionType: 'water',
          subscriptionId: _selectedPlan?.id,
          subscriptionType: _selectedPlan == null || _selectedPlan!.isFree
              ? null
              : (_annualBilling ? 'annual' : 'monthly'),
          refNo: _refNoController.text.trim(),
        );

    if (!mounted) return;
    if (!ok) {
      final err = ref.read(authControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final authState = ref.watch(authControllerProvider);
    final countriesAsync = ref.watch(countriesProvider);
    final textTheme = Theme.of(context).textTheme;

    final topPadding = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          Container(
            height: topPadding,
            decoration: const BoxDecoration(gradient: AppColors.headerGradient),
          ),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(bottom: bottomInset + AppSpacing.lg),
              child: Column(
                children: [
                  Stack(
                    children: [
                      MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        child: McWaveHeroHeader(
                          title: l10n.tr('monthly_cards_000', defaultValue: AppConstants.appName),
                          logoSize: 72,
                          compact: true,
                        ),
                      ),
                      const Positioned(
                        top: AppSpacing.sm,
                        right: AppSpacing.lg,
                        child: AuthLanguageChip(),
                      ),
                      Positioned(
                        top: AppSpacing.xs,
                        left: AppSpacing.xs,
                        child: IconButton(
                          tooltip: 'Back',
                          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.surface),
                          onPressed: () {
                            if (_stepSelectPlan) {
                              setState(() => _stepSelectPlan = false);
                            } else {
                              context.pop();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: _stepSelectPlan
                  ? _buildPlanSelectionStep(context, authState.isLoading)
                  : _buildDetailsStep(context, l10n, countriesAsync, authState.isLoading, textTheme),
            ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsStep(
    BuildContext context,
    AppLocalizations l10n,
    AsyncValue<List<CountryItem>> countriesAsync,
    bool isLoading,
    TextTheme textTheme,
  ) {
    final statesAsync = _selectedCountry != null
        ? ref.watch(statesByCountryProvider(_selectedCountry!.id))
        : null;
    final citiesAsync = _selectedState != null
        ? ref.watch(citiesByStateProvider(_selectedState!.id))
        : null;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.tr('create_account', defaultValue: 'Create Account'),
            style: textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.tr(
              'join_us_started',
              defaultValue: 'Join us and get started',
            ),
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          McTextField(
            controller: _nameController,
            hintText: l10n.tr(
              'firm_name_hint',
              defaultValue: 'Firm / Shop / Company Name',
            ),
            prefixIcon: Icons.storefront_outlined,
            textInputAction: TextInputAction.next,
            validator: (v) =>
                Validators.requiredField(v, label: 'Business name'),
          ),
          const SizedBox(height: AppSpacing.md),
          countriesAsync.when(
            data: (countries) {
              if (_selectedCountry == null && countries.isNotEmpty) {
                final india = countries.where((c) => c.name.toLowerCase() == 'india');
                if (india.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _selectedCountry == null) {
                      setState(() => _selectedCountry = india.first);
                    }
                  });
                }
              }
              return McDropdownField<CountryItem>(
                hintText: l10n.tr('select_country', defaultValue: 'Select Country'),
                prefixIcon: Icons.public_rounded,
                value: _selectedCountry,
                validator: (v) =>
                    v == null ? 'Please select your country' : null,
                items: countries
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                    .toList(),
                onChanged: (country) {
                  setState(() {
                    _selectedCountry = country;
                    _selectedState = null;
                    _selectedCity = null;
                  });
                },
              );
            },
            loading: () => Row(
              children: [
                const Expanded(child: LinearProgressIndicator()),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  l10n.tr('loading_countries', defaultValue: 'Loading countries...'),
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            error: (_, _) => InkWell(
              onTap: () => ref.invalidate(countriesProvider),
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: InputDecoration(
                  hintText: 'Could not load countries. Tap to retry',
                  prefixIcon: const Icon(Icons.public_rounded),
                  suffixIcon: const Icon(Icons.refresh_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Could not load countries. Tap to retry',
                  style: textTheme.bodyMedium,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (statesAsync != null)
            statesAsync.when(
              data: (states) => McDropdownField<StateItem>(
                hintText: l10n.tr('select_state', defaultValue: 'Select State'),
                prefixIcon: Icons.location_on_outlined,
                value: _selectedState,
                items: states
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.name)))
                    .toList(),
                onChanged: (state) {
                  setState(() {
                    _selectedState = state;
                    _selectedCity = null;
                  });
                },
              ),
              loading: () => Row(
                children: [
                  const Expanded(child: LinearProgressIndicator()),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    l10n.tr('loading_states', defaultValue: 'Loading states...'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
              error: (err, _) => InkWell(
                onTap: () => ref.invalidate(
                  statesByCountryProvider(_selectedCountry!.id),
                ),
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    suffixIcon: const Icon(Icons.refresh_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Failed to load states (${extractErrorMessage(err)}). Tap to retry',
                    style: textTheme.bodyMedium,
                  ),
                ),
              ),
            ),
          if (statesAsync != null) const SizedBox(height: AppSpacing.md),
          if (citiesAsync != null)
            citiesAsync.when(
              data: (cities) => McDropdownField<CityItem>(
                hintText: l10n.tr('select_city', defaultValue: 'Select City'),
                prefixIcon: Icons.location_city_outlined,
                value: _selectedCity,
                items: cities
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                    .toList(),
                onChanged: (city) => setState(() => _selectedCity = city),
              ),
              loading: () => Row(
                children: [
                  const Expanded(child: LinearProgressIndicator()),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    l10n.tr('loading_cities', defaultValue: 'Loading cities...'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
              error: (err, _) => InkWell(
                onTap: () =>
                    ref.invalidate(citiesByStateProvider(_selectedState!.id)),
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.location_city_outlined),
                    suffixIcon: const Icon(Icons.refresh_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Failed to load cities (${extractErrorMessage(err)}). Tap to retry',
                    style: textTheme.bodyMedium,
                  ),
                ),
              ),
            ),
          if (citiesAsync != null) const SizedBox(height: AppSpacing.md),
          McPhoneField(
            controller: _phoneController,
            countryCode: '+${_selectedCountry?.phonecode ?? 91}',
            hintText: l10n.tr('phone_number', defaultValue: 'Phone Number'),
            onChanged: _checkPhoneUnique,
            validator: (v) => _phoneTakenError ?? Validators.phone(v),
          ),
          const SizedBox(height: AppSpacing.md),
          McTextField(
            controller: _emailController,
            hintText: l10n.tr('email_hint', defaultValue: 'Email'),
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            onChanged: _checkEmailUnique,
            validator: (v) => _emailTakenError ?? Validators.email(v),
          ),
          const SizedBox(height: AppSpacing.md),
          McTextField(
            controller: _passwordController,
            hintText: l10n.tr('password_143', defaultValue: 'Password'),
            prefixIcon: Icons.lock_outline_rounded,
            isPassword: true,
            validator: (v) => Validators.password(v, minLength: 6),
          ),
          const SizedBox(height: AppSpacing.md),
          McTextField(
            controller: _confirmController,
            hintText: l10n.tr('confirm_password', defaultValue: 'Confirm Password'),
            prefixIcon: Icons.lock_outline_rounded,
            isPassword: true,
            validator: (v) =>
                Validators.confirmPassword(v, _passwordController.text),
          ),
          const SizedBox(height: AppSpacing.lg),
          McPrimaryButton(
            label: l10n.tr('signup_btn', defaultValue: 'Signup'),
            icon: Icons.person_add_alt_1_rounded,
            isLoading: isLoading,
            onPressed: _onSignupPressed,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                l10n.tr(
                  'already_have_account',
                  defaultValue: 'Already have an account?',
                ),
                style: textTheme.bodyMedium,
              ),
              TextButton(
                onPressed: () => context.pop(),
                child: Text(
                  l10n.tr('login_btn', defaultValue: 'Login'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlanSelectionStep(BuildContext context, bool isLoading) {
    final textTheme = Theme.of(context).textTheme;
    final plansAsync =
        ref.watch(plansByCountryProvider(_selectedCountry?.name ?? 'India'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Select Plan',
          style: textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Start with a Free 20-Day Trial or select a monthly/annual plan.',
          style: textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        McSegmentedTabs(
          tabs: const ['Monthly Billing', 'Annual Billing'],
          selectedIndex: _annualBilling ? 1 : 0,
          onChanged: (idx) => setState(() => _annualBilling = idx == 1),
        ),
        const SizedBox(height: AppSpacing.md),
        plansAsync.when(
          data: (plans) {
            if (_selectedPlan == null && plans.isNotEmpty) {
              _selectedPlan = plans.first;
            }
            return Column(
              children: plans.map((plan) {
                final isSelected = _selectedPlan?.id == plan.id;
                final price = _annualBilling ? plan.annualPrice : plan.monthlyPrice;
                final period = _annualBilling ? '/year' : '/month';
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: InkWell(
                    onTap: () => setState(() => _selectedPlan = plan),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.skyTint : AppColors.surface,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(
                          color: isSelected ? AppColors.primaryBlue : AppColors.border,
                          width: isSelected ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: isSelected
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
                                  '${plan.customerLimit} Customers • ${plan.driverLimit} Drivers • ${plan.productLimit} Products',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            plan.isFree ? 'Free' : '₹$price$period',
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
              }).toList(),
            );
          },
          loading: () => const McLoadingShimmer(itemCount: 3, itemHeight: 68),
          error: (err, _) => McErrorView(
            message: extractErrorMessage(err),
            onRetry: () => ref.invalidate(
              plansByCountryProvider(_selectedCountry?.name ?? 'India'),
            ),
          ),
        ),
        if (_selectedPlan != null && !_selectedPlan!.isFree) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Payment Confirmation', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Email receipt to sanjay@creatoactive.com or WhatsApp ${AppConstants.supportPhone}',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    McSecondaryButton(
                      label: 'WhatsApp',
                      icon: Icons.chat_outlined,
                      softFill: true,
                      height: 38,
                      onPressed: () => ref
                          .read(launcherServiceProvider)
                          .openWhatsApp(phoneDigits: '919767713692'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    McSecondaryButton(
                      label: 'Email',
                      icon: Icons.email_outlined,
                      height: 38,
                      onPressed: () => ref
                          .read(launcherServiceProvider)
                          .sendEmail(toEmail: 'sanjay@creatoactive.com'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                McTextField(
                  controller: _refNoController,
                  hintText: 'Payment Reference No. (optional)',
                  prefixIcon: Icons.receipt_long_outlined,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: McSecondaryButton(
                label: 'Back',
                onPressed: isLoading
                    ? null
                    : () => setState(() => _stepSelectPlan = false),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 2,
              child: McPrimaryButton(
                label: 'Complete Signup',
                isLoading: isLoading,
                onPressed: _submitRegistration,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
