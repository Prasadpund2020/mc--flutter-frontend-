import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../providers/auth_providers.dart';

/// Authenticated Update Password screen replacing legacy `update_password.html`.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await ref.read(authControllerProvider.notifier).changePassword(
          currentPassword: _currentController.text,
          newPassword: _newController.text,
        );
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Password updated successfully');
      context.pop();
    } else {
      final err = ref.read(authControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return McScaffold(
      title: l10n.tr('update_password_title', defaultValue: 'Update Password'),
      enableDrawer: true,
      leading: IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back_rounded, color: AppColors.surface),
        onPressed: () {
          final router = GoRouter.maybeOf(context);
          if (router != null && router.canPop()) {
            router.pop();
          } else {
            Navigator.maybePop(context);
          }
        },
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  McTextField(
                    controller: _currentController,
                    hintText: l10n.tr(
                      'enter_existing_password_122',
                      defaultValue: 'Enter Existing Password',
                    ),
                    prefixIcon: Icons.shield_outlined,
                    isPassword: true,
                    validator: (v) =>
                        Validators.requiredField(v, label: 'Existing password'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  McTextField(
                    controller: _newController,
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
                    validator: (v) =>
                        Validators.confirmPassword(v, _newController.text),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  McPrimaryButton(
                    label: l10n.tr('update_054', defaultValue: 'Update'),
                    icon: Icons.check_circle_outline_rounded,
                    isLoading: isLoading,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
