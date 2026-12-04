import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/config/app_constants.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../data/models/auth_models.dart';
import '../data/repositories/auth_repository.dart';
import '../providers/auth_providers.dart';

enum _ForgotStep { requestOtp, verifyOtp, resetPassword }

/// Forgot Password -> OTP Verification -> Password Reset screen (Proposed UI Image 3).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.initialRole = AppUserRole.vendor,
  });

  final AppUserRole initialRole;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  late AppUserRole _userType;
  _ForgotStep _step = _ForgotStep.requestOtp;
  bool _submitting = false;

  OtpRequestResult? _otpResult;
  String? _resetToken;
  int _secondsRemaining = 0;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _userType = widget.initialRole;
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _identifierController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _startTimer(int seconds) {
    _countdownTimer?.cancel();
    setState(() => _secondsRemaining = seconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  Future<void> _sendOtp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    try {
      final result = await ref.read(authRepositoryProvider).requestOtp(
            userType: _userType,
            identifier: _identifierController.text.trim(),
          );
      if (!mounted) return;
      _otpResult = result;
      _startTimer(result.expiresInSeconds);
      setState(() => _step = _ForgotStep.verifyOtp);
    } catch (err) {
      if (mounted) McToast.showError(context, extractErrorMessage(err));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final challenge = _otpResult?.challengeToken;
    if (challenge == null || challenge.isEmpty) return;

    setState(() => _submitting = true);
    try {
      final resetToken = await ref.read(authRepositoryProvider).verifyOtp(
            userType: _userType,
            identifier: _identifierController.text.trim(),
            otp: int.parse(_otpController.text.trim()),
            challengeToken: challenge,
          );
      if (!mounted) return;
      _resetToken = resetToken;
      setState(() => _step = _ForgotStep.resetPassword);
    } catch (err) {
      if (mounted) McToast.showError(context, extractErrorMessage(err));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final token = _resetToken;
    if (token == null || token.isEmpty) return;

    setState(() => _submitting = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(
            resetToken: token,
            newPassword: _passwordController.text,
          );
      if (!mounted) return;
      McToast.showSuccess(context, 'Password reset successfully. Please login.');
      context.pop();
    } catch (err) {
      if (mounted) McToast.showError(context, extractErrorMessage(err));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _handleBack() {
    if (_step == _ForgotStep.verifyOtp) {
      setState(() => _step = _ForgotStep.requestOtp);
      return;
    }
    if (_step == _ForgotStep.resetPassword) {
      setState(() => _step = _ForgotStep.verifyOtp);
      return;
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xl,
            ),
            child: Column(
              children: [
                const McBrandLogo(size: 86),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.tr('monthly_cards_000', defaultValue: AppConstants.appName),
                  style: textTheme.headlineMedium?.copyWith(color: AppColors.surface),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppConstants.appTagline,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.surface.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 4),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.controlNavy.withValues(alpha: 0.16),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            onTap: _handleBack,
                            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                size: 20,
                                color: AppColors.controlNavy,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          switch (_step) {
                            _ForgotStep.requestOtp => l10n.tr(
                                'forgot_password_126',
                                defaultValue: 'Forgot Password?',
                              ),
                            _ForgotStep.verifyOtp => l10n.tr(
                                'verify_otp',
                                defaultValue: 'Verify OTP',
                              ),
                            _ForgotStep.resetPassword => l10n.tr(
                                'set_new_password',
                                defaultValue: 'Set New Password',
                              ),
                          },
                          style: textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (_step == _ForgotStep.requestOtp) ...[
                          Text(
                            "Enter your mobile number or email id and we'll send you OTP to reset your password.",
                            style: textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          McSegmentedTabs(
                            tabs: const ['Vendor', 'Driver', 'Customer'],
                            selectedIndex: _userType.index,
                            onChanged: (idx) => setState(
                              () => _userType = AppUserRole.values[idx],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          McTextField(
                            controller: _identifierController,
                            hintText: l10n.tr(
                              'enter_mobile_or_email',
                              defaultValue: 'Enter Mobile Number/Email Id',
                            ),
                            prefixIcon: Icons.phone_rounded,
                            keyboardType: TextInputType.emailAddress,
                            validator: Validators.identifier,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          McPrimaryButton(
                            label: l10n.tr('send_otp', defaultValue: 'Send OTP'),
                            icon: Icons.send_rounded,
                            isLoading: _submitting,
                            onPressed: _sendOtp,
                          ),
                        ] else if (_step == _ForgotStep.verifyOtp) ...[
                          Text(
                            _otpResult?.isWhatsApp == true
                                ? '${l10n.tr('check_wa_otp', defaultValue: 'Please check WhatsApp for OTP')} (${_otpResult?.maskedTarget ?? ''})'
                                : '${l10n.tr('check_email_otp', defaultValue: 'Please check your email for OTP')} (${_otpResult?.maskedTarget ?? ''})',
                            style: textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          McTextField(
                            controller: _otpController,
                            hintText: l10n.tr('enter_otp', defaultValue: 'Enter OTP'),
                            prefixIcon: Icons.pin_outlined,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            validator: (val) {
                              if (val == null || val.trim().length != 6) {
                                return 'Enter the 6-digit OTP';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          McPrimaryButton(
                            label: l10n.tr('verify_otp', defaultValue: 'Verify OTP'),
                            icon: Icons.verified_user_outlined,
                            isLoading: _submitting,
                            onPressed: _verifyOtp,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextButton(
                            onPressed: (_secondsRemaining > 0 || _submitting)
                                ? null
                                : _sendOtp,
                            child: Text(
                              _secondsRemaining > 0
                                  ? 'Resend OTP in ${_secondsRemaining}s'
                                  : l10n.tr('resend_otp', defaultValue: 'Resend OTP'),
                            ),
                          ),
                        ] else ...[
                          Text(
                            'Create a strong password (at least 6 characters).',
                            style: textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          McTextField(
                            controller: _passwordController,
                            hintText: l10n.tr('new_password_125', defaultValue: 'New Password'),
                            prefixIcon: Icons.lock_outline_rounded,
                            isPassword: true,
                            validator: (v) => Validators.password(v, minLength: 6),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          McTextField(
                            controller: _confirmController,
                            hintText: l10n.tr(
                              'confirm_password_124',
                              defaultValue: 'Confirm Password',
                            ),
                            prefixIcon: Icons.lock_outline_rounded,
                            isPassword: true,
                            validator: (v) => Validators.confirmPassword(
                              v,
                              _passwordController.text,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          McPrimaryButton(
                            label: l10n.tr(
                              'set_new_password',
                              defaultValue: 'Set New Password',
                            ),
                            icon: Icons.check_circle_outline_rounded,
                            isLoading: _submitting,
                            onPressed: _resetPassword,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            const Expanded(child: Divider(color: AppColors.border)),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                              ),
                              child: Text('OR', style: textTheme.bodyMedium),
                            ),
                            const Expanded(child: Divider(color: AppColors.border)),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          onPressed: () => context.pop(),
                          child: const Text(
                            'Back to Login',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
