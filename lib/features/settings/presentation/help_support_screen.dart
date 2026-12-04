import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/config/app_constants.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/launcher_service.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/settings_providers.dart';

/// Help & Support screen backed by `POST /api/v1/public/help` + phone/WhatsApp.
class HelpSupportScreen extends ConsumerStatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  ConsumerState<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ConsumerState<HelpSupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  String _topic = 'General Inquiry';

  @override
  void initState() {
    super.initState();
    final user = ref.read(sessionProvider).user;
    if (user != null) {
      _nameCtrl.text = user.name;
      _mobileCtrl.text = user.contact ?? '';
      _emailCtrl.text = user.email ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok =
        await ref.read(vendorSettingsControllerProvider.notifier).submitHelpQuery(
              name: _nameCtrl.text,
              mobile: _mobileCtrl.text,
              email: _emailCtrl.text,
              topic: _topic,
              message: _messageCtrl.text,
            );
    if (!mounted) return;
    if (ok) {
      McToast.showSuccess(context, 'Support request sent. We will contact you soon.');
      context.pop();
    } else {
      final err = ref.read(vendorSettingsControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(vendorSettingsControllerProvider).isLoading;
    final launcher = ref.read(launcherServiceProvider);

    return McScaffold(
      title: 'Help & Support',
      enableDrawer: true,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: McSecondaryButton(
                    label: 'Call Support',
                    icon: Icons.phone_rounded,
                    softFill: true,
                    onPressed: () =>
                        launcher.callPhone(AppConstants.supportPhone),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: McSecondaryButton(
                    label: 'WhatsApp',
                    icon: Icons.chat_outlined,
                    softFill: true,
                    onPressed: () =>
                        launcher.openWhatsApp(phoneDigits: '919767713692'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      McTextField(
                        controller: _nameCtrl,
                        hintText: 'Your Name',
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) =>
                            Validators.requiredField(v, label: 'Name'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McPhoneField(
                        controller: _mobileCtrl,
                        hintText: 'Mobile Number',
                        validator: Validators.phone,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _emailCtrl,
                        hintText: 'Email',
                        prefixIcon: Icons.email_outlined,
                        validator: Validators.email,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McDropdownField<String>(
                        hintText: 'Select Topic',
                        prefixIcon: Icons.topic_outlined,
                        value: _topic,
                        items: const [
                          DropdownMenuItem(
                              value: 'General Inquiry',
                              child: Text('General Inquiry')),
                          DropdownMenuItem(
                              value: 'Subscription & Billing',
                              child: Text('Subscription & Billing')),
                          DropdownMenuItem(
                              value: 'Technical Issue',
                              child: Text('Technical Issue')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _topic = v);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _messageCtrl,
                        hintText: 'Describe how we can help...',
                        maxLines: 4,
                        validator: (v) =>
                            Validators.requiredField(v, label: 'Message'),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      McPrimaryButton(
                        label: 'Send Message',
                        icon: Icons.send_rounded,
                        isLoading: isLoading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
