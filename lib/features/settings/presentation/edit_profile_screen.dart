import '../../../core/services/business_timezone.dart';
import 'gst_billing_screen.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../app/config/app_config.dart';
import '../../../app/router/route_names.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/data/models/auth_models.dart';
import '../../auth/data/models/geo_models.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/vendor_profile_models.dart';
import '../providers/settings_providers.dart';

/// Vendor Profile hub screen with separate Profile Details, Bank Details, and Update Password screens.
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  String? _resolveLogoUrl(String? logo) {
    if (logo == null || logo.trim().isEmpty) return null;
    if (logo.startsWith('http://') || logo.startsWith('https://')) return logo;
    final origin = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/api/v1/?$'), '');
    return '$origin$logo';
  }

  Future<void> _pickAndUploadLogo(
    BuildContext context,
    WidgetRef ref,
    VendorProfile profile,
  ) async {
    if (!profile.plan.editProfilePic) {
      McToast.showInfo(
        context,
        'Upgrade to a Pro plan to customize your business logo.',
      );
      return;
    }

    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a Photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final file = await picker.pickImage(source: source, imageQuality: 90);
    if (file == null) return;

    final rawBytes = await file.readAsBytes();
    if (!context.mounted) return;
    final croppedBytes = await showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _LogoCropDialog(imageBytes: rawBytes),
    );
    if (croppedBytes == null || !context.mounted) return;

    final updated = await ref
        .read(vendorSettingsControllerProvider.notifier)
        .uploadLogo(bytes: croppedBytes, filename: 'logo.png');
    if (!context.mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, 'Business logo updated');
    } else {
      final err = ref.read(vendorSettingsControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  Future<void> _removeLogo(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Logo'),
        content: const Text('Do you want to remove your current business logo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final updated =
        await ref.read(vendorSettingsControllerProvider.notifier).removeLogo();
    if (!context.mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, 'Logo removed');
    }
  }

  void _showLogoPreview(BuildContext context, String? logoUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logo Preview'),
        content: SizedBox(
          width: 220,
          height: 220,
          child: logoUrl != null
              ? Image.network(logoUrl, fit: BoxFit.contain)
              : const Center(child: McBrandLogo(size: 120)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCommonAccountTiles(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    return [
      _ProfileMenuTile(
        icon: Icons.translate_rounded,
        title: l10n.tr('change_language', defaultValue: 'Change Language'),
        subtitle: kSupportedLanguages
            .firstWhere((language) => language.code == l10n.languageCode,
                orElse: () => kSupportedLanguages.first)
            .nativeName,
        onTap: () => LanguagePickerSheet.show(context),
      ),
      const SizedBox(height: AppSpacing.sm),
      _ProfileMenuTile(
        icon: Icons.lock_reset_rounded,
        title: l10n.tr(
          'update_password_title',
          defaultValue: 'Update Password',
        ),
        subtitle: 'Change your account password',
        onTap: () => context.push(RouteNames.changePasswordPath),
      ),
      const SizedBox(height: AppSpacing.sm),
      _ProfileMenuTile(
        icon: Icons.support_agent_rounded,
        title: 'Help & Support',
        subtitle: 'Contact support or submit a query',
        onTap: () => context.push(RouteNames.helpSupportPath),
      ),
      const SizedBox(height: AppSpacing.sm),
      _ProfileMenuTile(
        icon: Icons.system_update_rounded,
        title: 'Check for App Updates',
        subtitle: 'Configure when app is live on Play Store',
        onTap: () => McToast.showInfo(
          context,
          'Play Store update check will be configured once published.',
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final session = ref.watch(sessionProvider);

    if (session.role != AppUserRole.vendor) {
      return McScaffold(
        title: l10n.tr('profile', defaultValue: 'Profile'),
        body: _MemberProfileHub(
          user: session.user,
          role: session.role,
          commonTiles: _buildCommonAccountTiles(context, l10n),
        ),
      );
    }

    final profileAsync = ref.watch(vendorProfileProvider);
    final actionState = ref.watch(vendorSettingsControllerProvider);

    return McScaffold(
      title: l10n.tr('profile', defaultValue: 'Profile'),
      body: profileAsync.when(
        loading: () => const McLoadingShimmer(itemCount: 5, itemHeight: 74),
        error: (err, _) => McErrorView(
          message: extractErrorMessage(err),
          onRetry: () => ref.invalidate(vendorProfileProvider),
        ),
        data: (profile) {
          final logoUrl = _resolveLogoUrl(profile.logo);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 44,
                              backgroundColor: AppColors.skyTint,
                              backgroundImage:
                                  logoUrl != null ? NetworkImage(logoUrl) : null,
                              child: logoUrl == null
                                  ? const McBrandLogo(size: 72)
                                  : null,
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: InkWell(
                                onTap: () =>
                                    _pickAndUploadLogo(context, ref, profile),
                                child: const CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.primaryBlue,
                                  child: Icon(
                                    Icons.camera_alt_rounded,
                                    size: 16,
                                    color: AppColors.surface,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          profile.name,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.controlNavy,
                                  ),
                          textAlign: TextAlign.center,
                        ),
                        if (profile.contact.isNotEmpty ||
                            profile.email.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            [profile.contact, profile.email]
                                .where((s) => s.isNotEmpty)
                                .join(' • '),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.slate,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          children: [
                            McSecondaryButton(
                              label: l10n.tr(
                                'preview_logo_120',
                                defaultValue: 'Preview Logo',
                              ),
                              softFill: true,
                              height: 36,
                              onPressed: () =>
                                  _showLogoPreview(context, logoUrl),
                            ),
                            if (logoUrl != null)
                              McSecondaryButton(
                                label: l10n.tr(
                                  'remove_logo_121',
                                  defaultValue: 'Remove Logo',
                                ),
                                height: 36,
                                onPressed: actionState.isLoading
                                    ? null
                                    : () => _removeLogo(context, ref),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _ProfileMenuTile(
                  icon: Icons.person_outline_rounded,
                  title: 'Profile Details',
                  subtitle: 'Business name, phone, location, GST & UPI',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _ProfileDetailsScreen(profile: profile),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ProfileMenuTile(
                  icon: Icons.account_balance_outlined,
                  title: 'Bank Details',
                  subtitle: 'Bank name, account number, IFSC & branch',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _BankDetailsScreen(profile: profile),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ProfileMenuTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'GST Billing',
                  subtitle: 'Set one GST rate for all products',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const GstBillingScreen()),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ..._buildCommonAccountTiles(context, l10n),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MemberProfileHub extends StatelessWidget {
  const _MemberProfileHub({
    required this.user,
    required this.role,
    required this.commonTiles,
  });

  final AuthUser? user;
  final AppUserRole role;
  final List<Widget> commonTiles;

  String get _roleLabel =>
      role == AppUserRole.driver ? 'Driver Account' : 'Customer Account';

  @override
  Widget build(BuildContext context) {
    final displayName =
        (user?.name.trim().isNotEmpty ?? false) ? user!.name.trim() : _roleLabel;
    final phone = (user?.contact ?? '').trim();
    final phoneDisplay = phone.isEmpty
        ? ''
        : '+${user?.contactCode ?? 91} $phone';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.skyTint,
                    child: Text(
                      Formatters.initials(displayName),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    displayName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.skyTint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _roleLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  if (phoneDisplay.isNotEmpty ||
                      (user?.email?.trim().isNotEmpty ?? false)) ...[
                    const SizedBox(height: 6),
                    Text(
                      [
                        if (phoneDisplay.isNotEmpty) phoneDisplay,
                        if (user?.email?.trim().isNotEmpty ?? false)
                          user!.email!.trim(),
                      ].join(' • '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.mutedText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _ProfileMenuTile(
            icon: Icons.person_outline_rounded,
            title: 'Profile Details',
            subtitle: 'View your name, phone, email & account info',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _MemberProfileDetailsScreen(
                  user: user,
                  role: role,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...commonTiles,
        ],
      ),
    );
  }
}

class _MemberProfileDetailsScreen extends StatelessWidget {
  const _MemberProfileDetailsScreen({
    required this.user,
    required this.role,
  });

  final AuthUser? user;
  final AppUserRole role;

  @override
  Widget build(BuildContext context) {
    final roleLabel = role == AppUserRole.driver ? 'Driver' : 'Customer';
    final phone = (user?.contact ?? '').trim();
    final phoneDisplay =
        phone.isEmpty ? '-' : '+${user?.contactCode ?? 91} $phone';
    final email = (user?.email ?? '').trim();
    final accountId = role == AppUserRole.driver
        ? (user?.driverId ?? user?.id)
        : (user?.customerId ?? user?.id);

    return McScaffold(
      title: 'Profile Details',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _InfoRow(label: 'Name', value: user?.name ?? '-'),
                _InfoRow(label: 'Role', value: roleLabel),
                _InfoRow(label: 'Phone', value: phoneDisplay),
                _InfoRow(
                  label: 'Email',
                  value: email.isEmpty ? '-' : email,
                ),
                if (accountId != null)
                  _InfoRow(label: '$roleLabel ID', value: '$accountId'),
                if (user?.vendorId != null)
                  _InfoRow(label: 'Vendor ID', value: '${user!.vendorId}'),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.skyTint,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.primaryBlue,
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Profile details are managed by your vendor. Contact your vendor to update name or phone.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.controlNavy,
                          ),
                        ),
                      ),
                    ],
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.controlNavy,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppColors.skyTint,
          child: Icon(icon, color: AppColors.primaryBlue, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.controlNavy,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.mutedText,
        ),
      ),
    );
  }
}

class _ProfileDetailsScreen extends ConsumerStatefulWidget {
  const _ProfileDetailsScreen({required this.profile});

  final VendorProfile profile;

  @override
  ConsumerState<_ProfileDetailsScreen> createState() =>
      _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends ConsumerState<_ProfileDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _defaultRateCtrl;
  String? _timezone;

  Future<void> _chooseTimezone() async {
    final current = _timezone ?? widget.profile.timezone;
    final zones = await BusinessTimezone.available(current);
    if (!mounted) return;
    var search = '';
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (sheet) => StatefulBuilder(
        builder: (context, refresh) {
          final matches = zones
              .where(
                (zone) => zone
                    .toLowerCase()
                    .replaceAll('_', ' ')
                    .contains(search),
              )
              .toList();
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.65,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          color: AppColors.primaryBlue,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        const Expanded(
                          child: Text(
                            'Business Time Zone',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.controlNavy,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.mutedText,
                          ),
                          onPressed: () => Navigator.pop(sheet),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: McTextField(
                      hintText: 'Search city or time zone',
                      prefixIcon: Icons.search_rounded,
                      onChanged: (value) => refresh(
                        () => search =
                            value.trim().toLowerCase().replaceAll('_', ' '),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Divider(height: 1),
                  Expanded(
                    child: matches.isEmpty
                        ? const Center(
                            child: Text(
                              'No matching time zones',
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 13,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: matches.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (_, index) {
                              final zone = matches[index];
                              final selected = zone == current;
                              return ListTile(
                                title: Text(
                                  zone.replaceAll('_', ' '),
                                  style: TextStyle(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? AppColors.primaryBlue
                                        : AppColors.controlNavy,
                                  ),
                                ),
                                trailing: selected
                                    ? const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.primaryBlue,
                                      )
                                    : null,
                                onTap: () => Navigator.pop(sheet, zone),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (mounted && choice != null) setState(() => _timezone = choice);
  }

  late final TextEditingController _gstCtrl;
  late final TextEditingController _upiCtrl;

  bool _loadGeoPickers = false;
  int? _countryId;
  int? _stateId;
  int? _cityId;
  String? _countryName;
  String? _stateName;
  String? _cityName;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl = TextEditingController(text: p.name);
    _phoneCtrl = TextEditingController(text: p.contact);
    _emailCtrl = TextEditingController(text: p.email);
    _locationCtrl = TextEditingController(text: p.location);
    _defaultRateCtrl = TextEditingController(
      text: p.defaultRate > 0 ? '${p.defaultRate}' : '',
    );
    _gstCtrl = TextEditingController(text: p.gst);
    _upiCtrl = TextEditingController(text: p.upid);
    _countryId = p.countryId;
    _stateId = p.stateId;
    _cityId = p.cityId;
    _countryName = p.countryName;
    _stateName = p.stateName;
    _cityName = p.cityName;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _locationCtrl.dispose();
    _defaultRateCtrl.dispose();
    _gstCtrl.dispose();
    _upiCtrl.dispose();
    super.dispose();
  }

  Widget _buildGeoDisplayField({
    required String label,
    required String? displayValue,
    required IconData prefixIcon,
    bool isLoading = false,
    VoidCallback? onTap,
  }) {
    final hasValue = displayValue != null && displayValue.trim().isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: InputDecorator(
        decoration: InputDecoration(
          prefixIcon: Icon(prefixIcon, size: 20, color: AppColors.primaryBlue),
          suffixIcon: isLoading
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.mutedText,
                ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          ),
        ),
        child: Text(
          hasValue ? displayValue.trim() : label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: hasValue
                    ? Theme.of(context).colorScheme.onSurface
                    : AppColors.mutedText,
                fontWeight: hasValue ? FontWeight.w500 : FontWeight.w400,
              ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final updated = await ref
        .read(vendorSettingsControllerProvider.notifier)
        .updateProfile(
          name: _nameCtrl.text.trim(),
          contact: _phoneCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          countryId: _countryId,
          stateId: _stateId,
          cityId: _cityId,
          location: _locationCtrl.text.trim(),
          defaultRate: int.tryParse(_defaultRateCtrl.text.trim()),
          timezone: _timezone,
          gst: _gstCtrl.text.trim(),
          upid: _upiCtrl.text.trim(),
        );
    if (!mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, 'Profile details updated');
      Navigator.of(context).pop();
    } else {
      final err = ref.read(vendorSettingsControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final actionState = ref.watch(vendorSettingsControllerProvider);
    final countriesAsync =
        _loadGeoPickers ? ref.watch(countriesProvider) : null;
    final statesAsync = (_loadGeoPickers && _countryId != null && _countryId! > 0)
        ? ref.watch(statesByCountryProvider(_countryId!))
        : null;
    final citiesAsync = (_loadGeoPickers && _stateId != null && _stateId! > 0)
        ? ref.watch(citiesByStateProvider(_stateId!))
        : null;

    return McScaffold(
      title: 'Profile Details',
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      McTextField(
                        controller: _nameCtrl,
                        hintText: 'Vendor Name',
                        prefixIcon: Icons.storefront_outlined,
                        validator: (v) => Validators.requiredField(
                          v,
                          label: 'Vendor name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (!_loadGeoPickers) ...[
                        _buildGeoDisplayField(
                          label: 'Select Country',
                          displayValue: _countryName,
                          prefixIcon: Icons.public_rounded,
                          onTap: () => setState(() => _loadGeoPickers = true),
                        ),
                        if (_countryId != null && _countryId! > 0) ...[
                          const SizedBox(height: AppSpacing.md),
                          _buildGeoDisplayField(
                            label: 'Select State',
                            displayValue: _stateName,
                            prefixIcon: Icons.location_on_outlined,
                            onTap: () => setState(() => _loadGeoPickers = true),
                          ),
                        ],
                        if (_stateId != null && _stateId! > 0) ...[
                          const SizedBox(height: AppSpacing.md),
                          _buildGeoDisplayField(
                            label: 'Select City',
                            displayValue: _cityName,
                            prefixIcon: Icons.location_city_outlined,
                            onTap: () => setState(() => _loadGeoPickers = true),
                          ),
                        ],
                      ] else ...[
                        countriesAsync!.when(
                          data: (countries) {
                            final currentCountry = countries
                                .where((c) => c.id == _countryId)
                                .firstOrNull;
                            return McDropdownField<CountryItem>(
                              hintText: 'Select Country',
                              prefixIcon: Icons.public_rounded,
                              value: currentCountry,
                              items: countries
                                  .map((c) => DropdownMenuItem(
                                      value: c, child: Text(c.name)))
                                  .toList(),
                              onChanged: (c) => setState(() {
                                _countryId = c?.id;
                                _countryName = c?.name;
                                _stateId = null;
                                _stateName = null;
                                _cityId = null;
                                _cityName = null;
                              }),
                            );
                          },
                          loading: () => _buildGeoDisplayField(
                            label: 'Select Country',
                            displayValue: _countryName,
                            prefixIcon: Icons.public_rounded,
                            isLoading: true,
                          ),
                          error: (_, _) => _buildGeoDisplayField(
                            label: 'Select Country',
                            displayValue: _countryName,
                            prefixIcon: Icons.public_rounded,
                            onTap: () => ref.invalidate(countriesProvider),
                          ),
                        ),
                        if (statesAsync != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          statesAsync.when(
                            data: (states) {
                              final current = states
                                  .where((s) => s.id == _stateId)
                                  .firstOrNull;
                              return McDropdownField<StateItem>(
                                hintText: 'Select State',
                                prefixIcon: Icons.location_on_outlined,
                                value: current,
                                items: states
                                    .map((s) => DropdownMenuItem(
                                        value: s, child: Text(s.name)))
                                    .toList(),
                                onChanged: (s) => setState(() {
                                  _stateId = s?.id;
                                  _stateName = s?.name;
                                  _cityId = null;
                                  _cityName = null;
                                }),
                              );
                            },
                            loading: () => _buildGeoDisplayField(
                              label: 'Select State',
                              displayValue: _stateName,
                              prefixIcon: Icons.location_on_outlined,
                              isLoading: true,
                            ),
                            error: (_, _) => _buildGeoDisplayField(
                              label: 'Select State',
                              displayValue: _stateName,
                              prefixIcon: Icons.location_on_outlined,
                              onTap: () => ref.invalidate(
                                statesByCountryProvider(_countryId!),
                              ),
                            ),
                          ),
                        ],
                        if (citiesAsync != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          citiesAsync.when(
                            data: (cities) {
                              final current = cities
                                  .where((c) => c.id == _cityId)
                                  .firstOrNull;
                              return McDropdownField<CityItem>(
                                hintText: 'Select City',
                                prefixIcon: Icons.location_city_outlined,
                                value: current,
                                items: cities
                                    .map((c) => DropdownMenuItem(
                                        value: c, child: Text(c.name)))
                                    .toList(),
                                onChanged: (c) => setState(() {
                                  _cityId = c?.id;
                                  _cityName = c?.name;
                                }),
                              );
                            },
                            loading: () => _buildGeoDisplayField(
                              label: 'Select City',
                              displayValue: _cityName,
                              prefixIcon: Icons.location_city_outlined,
                              isLoading: true,
                            ),
                            error: (_, _) => _buildGeoDisplayField(
                              label: 'Select City',
                              displayValue: _cityName,
                              prefixIcon: Icons.location_city_outlined,
                              onTap: () => ref.invalidate(
                                citiesByStateProvider(_stateId!),
                              ),
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: AppSpacing.md),
                      McPhoneField(
                        controller: _phoneCtrl,
                        countryCode: '+${widget.profile.contactCode}',
                        hintText: 'Phone Number',
                        validator: (v) => Validators.phone(
                          v,
                          countryCode: widget.profile.contactCode,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _emailCtrl,
                        hintText: 'Email',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.email,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _locationCtrl,
                        hintText: 'Address / Location (Optional)',
                        prefixIcon: Icons.home_outlined,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _defaultRateCtrl,
                        hintText: 'Default Bottle Rate (Optional)',
                        prefixIcon: Icons.currency_rupee_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (widget.profile.timezone.isNotEmpty) ...[
                        _buildGeoDisplayField(
                          label: 'Business Time Zone',
                          displayValue: (_timezone ?? widget.profile.timezone)
                              .replaceAll('_', ' '),
                          prefixIcon: Icons.schedule_rounded,
                          onTap: _chooseTimezone,
                        ),
                        const Padding(
                          padding: EdgeInsets.only(
                            left: AppSpacing.md,
                            top: AppSpacing.xs,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Used for business dates and reminders.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.mutedText,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      McTextField(
                        controller: _gstCtrl,
                        hintText: 'Tax No. / GST (Optional)',
                        prefixIcon: Icons.receipt_long_outlined,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _upiCtrl,
                        hintText: 'UPI ID (Optional, e.g. name@upi)',
                        prefixIcon: Icons.qr_code_2_rounded,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              McPrimaryButton(
                label: l10n.tr('update_054', defaultValue: 'Update'),
                icon: Icons.check_circle_outline_rounded,
                isLoading: actionState.isLoading,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BankDetailsScreen extends ConsumerStatefulWidget {
  const _BankDetailsScreen({required this.profile});

  final VendorProfile profile;

  @override
  ConsumerState<_BankDetailsScreen> createState() => _BankDetailsScreenState();
}

class _BankDetailsScreenState extends ConsumerState<_BankDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _bankNameCtrl;
  late final TextEditingController _accNoCtrl;
  late final TextEditingController _ifscCtrl;
  late final TextEditingController _branchCtrl;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _bankNameCtrl = TextEditingController(text: p.bankname);
    _accNoCtrl = TextEditingController(text: p.accno);
    _ifscCtrl = TextEditingController(text: p.ifsc);
    _branchCtrl = TextEditingController(text: p.branchName);
  }

  @override
  void dispose() {
    _bankNameCtrl.dispose();
    _accNoCtrl.dispose();
    _ifscCtrl.dispose();
    _branchCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final updated = await ref
        .read(vendorSettingsControllerProvider.notifier)
        .updateProfile(
          bankname: _bankNameCtrl.text.trim(),
          accno: _accNoCtrl.text.trim(),
          ifsc: _ifscCtrl.text.trim(),
          branchName: _branchCtrl.text.trim(),
        );
    if (!mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, 'Bank details updated');
      Navigator.of(context).pop();
    } else {
      final err = ref.read(vendorSettingsControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final actionState = ref.watch(vendorSettingsControllerProvider);

    return McScaffold(
      title: 'Bank Details',
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      McTextField(
                        controller: _bankNameCtrl,
                        hintText: 'Bank Name',
                        prefixIcon: Icons.account_balance_outlined,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _accNoCtrl,
                        hintText: 'Account Number',
                        prefixIcon: Icons.credit_card_outlined,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _ifscCtrl,
                        hintText: 'IFSC Code',
                        prefixIcon: Icons.code_rounded,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _branchCtrl,
                        hintText: 'Branch Name',
                        prefixIcon: Icons.location_pin,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              McPrimaryButton(
                label: l10n.tr('update_054', defaultValue: 'Update'),
                icon: Icons.check_circle_outline_rounded,
                isLoading: actionState.isLoading,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _LogoCropDialog extends StatefulWidget {
  const _LogoCropDialog({required this.imageBytes});

  final Uint8List imageBytes;

  @override
  State<_LogoCropDialog> createState() => _LogoCropDialogState();
}

class _LogoCropDialogState extends State<_LogoCropDialog> {
  final _cropKey = GlobalKey();
  bool _exporting = false;

  Future<void> _confirmCrop() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final boundary =
          _cropKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        if (mounted) Navigator.of(context).pop(widget.imageBytes);
        return;
      }
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (!mounted) return;
      Navigator.of(context).pop(
        byteData?.buffer.asUint8List() ?? widget.imageBytes,
      );
    } catch (_) {
      if (mounted) Navigator.of(context).pop(widget.imageBytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      title: const Text(
        'Adjust Profile Image',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.controlNavy,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Slide and pinch to position your logo inside the circle.',
            style: TextStyle(fontSize: 12.5, color: AppColors.slate),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: 240,
            height: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipOval(
                  child: RepaintBoundary(
                    key: _cropKey,
                    child: Container(
                      width: 240,
                      height: 240,
                      color: AppColors.skyTint,
                      child: InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 4.0,
                        boundaryMargin: const EdgeInsets.all(120),
                        child: Image.memory(
                          widget.imageBytes,
                          fit: BoxFit.cover,
                          width: 240,
                          height: 240,
                        ),
                      ),
                    ),
                  ),
                ),
                IgnorePointer(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primaryBlue,
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _exporting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
          ),
          onPressed: _exporting ? null : _confirmCrop,
          child: _exporting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surface,
                  ),
                )
              : const Text('Save Logo'),
        ),
      ],
    );
  }
}
