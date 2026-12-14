import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/config/app_constants.dart';
import '../../../app/router/route_names.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/launcher_service.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../providers/auth_providers.dart';

/// Unified Login screen matching Proposed UI Image 2 for Vendor, Driver & Customer roles.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPinController = TextEditingController();

  int _roleIndex = 0; // 0: Vendor, 1: Driver, 2: Customer
  bool _rememberMe = true;

  // Customer PIN state machine: null = lookup mobile first, true = login with PIN, false = setup new PIN
  bool? _customerHasPin;

  AppUserRole get _selectedRole => switch (_roleIndex) {
        1 => AppUserRole.driver,
        2 => AppUserRole.customer,
        _ => AppUserRole.vendor,
      };

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _onRoleChanged(int index) {
    setState(() {
      _roleIndex = index;
      _customerHasPin = null;
      _passwordController.clear();
      _confirmPinController.clear();
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final authCtrl = ref.read(authControllerProvider.notifier);
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (_selectedRole == AppUserRole.vendor) {
      final ok = await authCtrl.loginVendor(
        identifier: identifier,
        password: password,
        rememberMe: _rememberMe,
      );
      _handleAuthResult(ok);
      return;
    }

    if (_selectedRole == AppUserRole.driver) {
      final ok = await authCtrl.loginDriver(
        contact: identifier,
        password: password,
        rememberMe: _rememberMe,
      );
      _handleAuthResult(ok);
      return;
    }

    // Customer flow: 1) check pin status -> 2) login or initial pin setup
    if (_customerHasPin == null) {
      final status = await authCtrl.checkCustomerPinStatus(identifier);
      if (!mounted) return;
      if (status != null) {
        setState(() => _customerHasPin = status.hasPin);
      } else {
        final err = ref.read(authControllerProvider).error;
        if (err != null) McToast.showError(context, extractErrorMessage(err));
      }
      return;
    }

    if (_customerHasPin == true) {
      final ok = await authCtrl.loginCustomer(
        contact: identifier,
        password: password,
        rememberMe: _rememberMe,
      );
      _handleAuthResult(ok);
    } else {
      final ok = await authCtrl.setupCustomerPin(
        contact: identifier,
        pin: password.trim(),
        rememberMe: _rememberMe,
      );
      _handleAuthResult(ok);
    }
  }

  void _handleAuthResult(bool ok) {
    if (!mounted || ok) return;
    final err = ref.read(authControllerProvider).error;
    if (err != null) {
      McToast.showError(context, extractErrorMessage(err));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;
    final textTheme = Theme.of(context).textTheme;

    final roleHeading = switch (_selectedRole) {
      AppUserRole.vendor => l10n.tr('vendor_login', defaultValue: 'Vendor Login'),
      AppUserRole.driver => l10n.tr('driver_login', defaultValue: 'Driver Login'),
      AppUserRole.customer =>
        l10n.tr('customer_login', defaultValue: 'Customer Login'),
    };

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
                    clipBehavior: Clip.none,
                    children: [
                      MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        child: McWaveHeroHeader(
                          title: l10n.tr('monthly_cards_000', defaultValue: AppConstants.appName),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.sm,
                            right: AppSpacing.lg,
                          ),
                          child: Semantics(
                            button: true,
                            label: l10n.tr(
                              'change_language',
                              defaultValue: 'Change Language',
                            ),
                            child: ActionChip(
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
                            backgroundColor:
                                AppColors.surface.withValues(alpha: 0.94),
                            side: BorderSide.none,
                            onPressed: () => LanguagePickerSheet.show(context),
                          ),
                          ),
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
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      roleHeading,
                      style: textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.tr(
                        'enter_details_continue',
                        defaultValue: 'Enter your details to continue',
                      ),
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    McSegmentedTabs(
                      tabs: [
                        l10n.tr('vendor_role', defaultValue: 'Vendor'),
                        l10n.tr('driver_role', defaultValue: 'Driver'),
                        l10n.tr('customer_role', defaultValue: 'Customer'),
                      ],
                      selectedIndex: _roleIndex,
                      onChanged: _onRoleChanged,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_selectedRole == AppUserRole.vendor)
                      McTextField(
                        controller: _identifierController,
                        hintText: l10n.tr(
                          'mobile_or_email',
                          defaultValue: 'Mobile Number / Email Id',
                        ),
                        prefixIcon: Icons.person_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: Validators.identifier,
                      )
                    else
                      McPhoneField(
                        controller: _identifierController,
                        hintText: l10n.tr(
                          'mobile_number_069',
                          defaultValue: 'Mobile Number',
                        ),
                        validator: Validators.phone,
                        onChanged: (_) {
                          if (_selectedRole == AppUserRole.customer &&
                              _customerHasPin != null) {
                            setState(() => _customerHasPin = null);
                          }
                        },
                      ),
                    if (_selectedRole != AppUserRole.customer ||
                        _customerHasPin != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _passwordController,
                        hintText: _selectedRole == AppUserRole.customer
                            ? (_customerHasPin == false
                                ? l10n.tr(
                                    'create_pin_hint',
                                    defaultValue: 'Create 4-6 Digit PIN',
                                  )
                                : l10n.tr(
                                    'enter_pin_password',
                                    defaultValue: 'Enter PIN / Password',
                                  ))
                            : l10n.tr('password_143', defaultValue: 'Password'),
                        prefixIcon: Icons.lock_outline_rounded,
                        isPassword: true,
                        keyboardType: _selectedRole == AppUserRole.customer &&
                                _customerHasPin == false
                            ? TextInputType.number
                            : TextInputType.text,
                        inputFormatters: _selectedRole == AppUserRole.customer &&
                                _customerHasPin == false
                            ? [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ]
                            : null,
                        validator: (val) {
                          if (_selectedRole == AppUserRole.customer &&
                              _customerHasPin == false) {
                            if (val == null || val.length < 4 || val.length > 6) {
                              return 'PIN must be 4 to 6 digits';
                            }
                            return null;
                          }
                          return Validators.requiredField(val, label: 'Password');
                        },
                      ),
                    ],
                    if (_selectedRole == AppUserRole.customer &&
                        _customerHasPin == false) ...[
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _confirmPinController,
                        hintText: 'Confirm 4-6 Digit PIN',
                        prefixIcon: Icons.lock_reset_rounded,
                        isPassword: true,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        validator: (val) => Validators.confirmPassword(
                          val,
                          _passwordController.text,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Semantics(
                          checked: _rememberMe,
                          label: l10n.tr(
                            'remember_me',
                            defaultValue: 'Remember Me',
                          ),
                          child: InkWell(
                            onTap: () =>
                                setState(() => _rememberMe = !_rememberMe),
                            borderRadius: BorderRadius.circular(8),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Checkbox(
                                    value: _rememberMe,
                                    activeColor: AppColors.primaryBlue,
                                    onChanged: (val) => setState(
                                      () => _rememberMe = val ?? false,
                                    ),
                                  ),
                                  Text(
                                    l10n.tr(
                                      'remember_me',
                                      defaultValue: 'Remember Me',
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => context.push(
                            '${RouteNames.forgotPasswordPath}?role=${_selectedRole.name}',
                          ),
                          child: Text(
                            l10n.tr(
                              'forgot_password_link',
                              defaultValue: 'Forgot Password?',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    McPrimaryButton(
                      label: _selectedRole == AppUserRole.customer &&
                              _customerHasPin == null
                          ? l10n.tr('continue_btn', defaultValue: 'Continue')
                          : (_selectedRole == AppUserRole.customer &&
                                  _customerHasPin == false
                              ? 'Set PIN & Continue'
                              : l10n.tr('login_btn', defaultValue: 'Login')),
                      icon: Icons.login_rounded,
                      isLoading: isLoading,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        const Expanded(child: Divider(color: AppColors.border)),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                          child: Text(
                            l10n.tr('or_divider', defaultValue: 'OR'),
                            style: textTheme.bodyMedium,
                          ),
                        ),
                        const Expanded(child: Divider(color: AppColors.border)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.tr(
                        'to_learn_more_about_monthly_cards_call_127',
                        defaultValue: 'To learn more about Monthly Cards call',
                      ),
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: McSecondaryButton(
                        label: AppConstants.supportPhone,
                        icon: Icons.phone_rounded,
                        softFill: true,
                        onPressed: () => ref
                            .read(launcherServiceProvider)
                            .callPhone(AppConstants.supportPhone),
                      ),
                    ),
                    if (_selectedRole == AppUserRole.vendor) ...[
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            l10n.tr(
                              'dont_have_account',
                              defaultValue: "Don't have an account?",
                            ),
                            style: textTheme.bodyMedium,
                          ),
                          TextButton(
                            onPressed: () => context.push(RouteNames.registerPath),
                            child: Text(
                              l10n.tr(
                                'create_account',
                                defaultValue: 'Create Account',
                              ),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
