import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/data/models/geo_models.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/vendor_profile_models.dart';
import '../providers/settings_providers.dart';

/// Vendor Edit Profile screen replacing `edit_profile.html` with modern UI.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _defaultRateCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _accNoCtrl = TextEditingController();
  final _ifscCtrl = TextEditingController();
  final _branchCtrl = TextEditingController();

  bool _hydrated = false;
  bool _loadGeoPickers = false;
  int? _countryId;
  int? _stateId;
  int? _cityId;
  String? _countryName;
  String? _stateName;
  String? _cityName;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _locationCtrl.dispose();
    _defaultRateCtrl.dispose();
    _gstCtrl.dispose();
    _upiCtrl.dispose();
    _bankNameCtrl.dispose();
    _accNoCtrl.dispose();
    _ifscCtrl.dispose();
    _branchCtrl.dispose();
    super.dispose();
  }

  void _hydrateFromProfile(VendorProfile profile) {
    if (_hydrated) return;
    _hydrated = true;
    _nameCtrl.text = profile.name;
    _phoneCtrl.text = profile.contact;
    _emailCtrl.text = profile.email;
    _locationCtrl.text = profile.location;
    _defaultRateCtrl.text =
        profile.defaultRate > 0 ? '${profile.defaultRate}' : '';
    _gstCtrl.text = profile.gst;
    _upiCtrl.text = profile.upid;
    _bankNameCtrl.text = profile.bankname;
    _accNoCtrl.text = profile.accno;
    _ifscCtrl.text = profile.ifsc;
    _branchCtrl.text = profile.branchName;
    _countryId = profile.countryId;
    _stateId = profile.stateId;
    _cityId = profile.cityId;
    _countryName = profile.countryName;
    _stateName = profile.stateName;
    _cityName = profile.cityName;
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

  String? _resolveLogoUrl(String? logo) {
    if (logo == null || logo.trim().isEmpty) return null;
    if (logo.startsWith('http://') || logo.startsWith('https://')) return logo;
    final origin = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/api/v1/?$'), '');
    return '$origin$logo';
  }

  Future<void> _pickAndUploadLogo(VendorProfile profile) async {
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

    final file = await picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final updated = await ref
        .read(vendorSettingsControllerProvider.notifier)
        .uploadLogo(bytes: bytes, filename: file.name);
    if (!mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, 'Business logo updated');
    } else {
      final err = ref.read(vendorSettingsControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  Future<void> _removeLogo() async {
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
    if (confirmed != true || !mounted) return;

    final updated =
        await ref.read(vendorSettingsControllerProvider.notifier).removeLogo();
    if (!mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, 'Logo removed');
    }
  }

  void _showLogoPreview(String? logoUrl) {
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

  Future<void> _saveProfile() async {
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
          gst: _gstCtrl.text.trim(),
          upid: _upiCtrl.text.trim(),
          bankname: _bankNameCtrl.text.trim(),
          accno: _accNoCtrl.text.trim(),
          ifsc: _ifscCtrl.text.trim(),
          branchName: _branchCtrl.text.trim(),
        );
    if (!mounted) return;
    if (updated != null) {
      McToast.showSuccess(context, 'Profile updated successfully');
    } else {
      final err = ref.read(vendorSettingsControllerProvider).error;
      if (err != null) McToast.showError(context, extractErrorMessage(err));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final profileAsync = ref.watch(vendorProfileProvider);
    final actionState = ref.watch(vendorSettingsControllerProvider);
    final countriesAsync =
        _loadGeoPickers ? ref.watch(countriesProvider) : null;

    return McScaffold(
      title: l10n.tr('edit_profile_021', defaultValue: 'Edit Profile'),
      enableDrawer: true,
      body: profileAsync.when(
        loading: () => const McLoadingShimmer(itemCount: 6, itemHeight: 56),
        error: (err, _) => McErrorView(
          message: extractErrorMessage(err),
          onRetry: () => ref.invalidate(vendorProfileProvider),
        ),
        data: (profile) {
          _hydrateFromProfile(profile);
          final logoUrl = _resolveLogoUrl(profile.logo);
          final statesAsync = (_loadGeoPickers && _countryId != null && _countryId! > 0)
              ? ref.watch(statesByCountryProvider(_countryId!))
              : null;
          final citiesAsync = (_loadGeoPickers && _stateId != null && _stateId! > 0)
              ? ref.watch(citiesByStateProvider(_stateId!))
              : null;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 46,
                                backgroundColor: AppColors.skyTint,
                                backgroundImage: logoUrl != null
                                    ? NetworkImage(logoUrl)
                                    : null,
                                child: logoUrl == null
                                    ? const McBrandLogo(size: 72)
                                    : null,
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: InkWell(
                                  onTap: () => _pickAndUploadLogo(profile),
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
                          Wrap(
                            spacing: AppSpacing.sm,
                            children: [
                              McSecondaryButton(
                                label: l10n.tr(
                                  'preview_logo_120',
                                  defaultValue: 'Preview Logo',
                                ),
                                softFill: true,
                                height: 38,
                                onPressed: () => _showLogoPreview(logoUrl),
                              ),
                              if (logoUrl != null)
                                McSecondaryButton(
                                  label: l10n.tr(
                                    'remove_logo_121',
                                    defaultValue: 'Remove Logo',
                                  ),
                                  height: 38,
                                  onPressed:
                                      actionState.isLoading ? null : _removeLogo,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                              onTap: () =>
                                  setState(() => _loadGeoPickers = true),
                            ),
                            if (_countryId != null && _countryId! > 0) ...[
                              const SizedBox(height: AppSpacing.md),
                              _buildGeoDisplayField(
                                label: 'Select State',
                                displayValue: _stateName,
                                prefixIcon: Icons.location_on_outlined,
                                onTap: () =>
                                    setState(() => _loadGeoPickers = true),
                              ),
                            ],
                            if (_stateId != null && _stateId! > 0) ...[
                              const SizedBox(height: AppSpacing.md),
                              _buildGeoDisplayField(
                                label: 'Select City',
                                displayValue: _cityName,
                                prefixIcon: Icons.location_city_outlined,
                                onTap: () =>
                                    setState(() => _loadGeoPickers = true),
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
                            countryCode: '+${profile.contactCode}',
                            hintText: 'Phone Number',
                            validator: Validators.phone,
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
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: ExpansionTile(
                      leading: const Icon(
                        Icons.account_balance_outlined,
                        color: AppColors.primaryBlue,
                      ),
                      title: const Text('Bank Details (Optional)'),
                      childrenPadding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      children: [
                        McTextField(
                          controller: _bankNameCtrl,
                          hintText: 'Bank Name',
                          prefixIcon: Icons.account_balance_rounded,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        McTextField(
                          controller: _accNoCtrl,
                          hintText: 'Account Number',
                          prefixIcon: Icons.numbers_rounded,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        McTextField(
                          controller: _ifscCtrl,
                          hintText: 'IFSC Code',
                          prefixIcon: Icons.code_rounded,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        McTextField(
                          controller: _branchCtrl,
                          hintText: 'Branch Name',
                          prefixIcon: Icons.location_pin,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  McPrimaryButton(
                    label: l10n.tr('update_054', defaultValue: 'Update'),
                    icon: Icons.check_circle_outline_rounded,
                    isLoading: actionState.isLoading,
                    onPressed: _saveProfile,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
