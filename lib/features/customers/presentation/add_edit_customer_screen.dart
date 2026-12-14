import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
 import '../../../app/config/app_constants.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/contact_picker_service.dart';
import '../../../core/services/launcher_service.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/data/models/geo_models.dart';
import '../../auth/providers/auth_providers.dart';
import '../../products/data/models/product_models.dart';
import '../../products/presentation/product_form_sheet.dart';
import '../../products/providers/product_providers.dart';
import '../../routes/data/models/route_models.dart';
import '../../routes/providers/route_providers.dart';
import '../../settings/providers/settings_providers.dart';
import '../data/models/customer_models.dart';
import '../providers/customer_providers.dart';

/// Add / Edit Customer screen matching Proposed UI Image 1 (Center) + `customer.html`.
class AddEditCustomerScreen extends ConsumerStatefulWidget {
  const AddEditCustomerScreen({super.key, this.existing});

  final CustomerItem? existing;

  @override
  ConsumerState<AddEditCustomerScreen> createState() =>
      _AddEditCustomerScreenState();
}

class _AddEditCustomerScreenState
    extends ConsumerState<AddEditCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _dispenserCtrl = TextEditingController();
  final _depositCtrl = TextEditingController();
  final _dueCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();

  bool _eventCustomer = false;
  bool _shareOnWhatsApp = false;
  int? _selectedCityId;
  int? _selectedProductId;
  int? _selectedRouteId;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    if (c != null) {
      _eventCustomer = c.eventCustomer;
      _phoneCtrl.text = c.contact ?? '';
      _nameCtrl.text = c.name;
      _addressCtrl.text = c.address;
      _emailCtrl.text = c.email;
      _rateCtrl.text = c.rate > 0 ? '${c.rate}' : '';
      _balanceCtrl.text = '${c.balanceCan}';
      _dispenserCtrl.text = '${c.dispenser}';
      _dueCtrl.text = c.dueAmount != 0 ? '${c.dueAmount}' : '';
      _gstCtrl.text = c.gst;
      _selectedCityId = c.cityId;
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _rateCtrl.dispose();
    _balanceCtrl.dispose();
    _dispenserCtrl.dispose();
    _depositCtrl.dispose();
    _dueCtrl.dispose();
    _gstCtrl.dispose();
    super.dispose();
  }

  Future<void> _importFromContacts() async {
    final picked = await ref.read(contactPickerServiceProvider).pickContact();
    if (picked == null || !mounted) return;
    setState(() {
      if (picked.phoneDigits.isNotEmpty) {
        _phoneCtrl.text = picked.phoneDigits;
      }
      if (_nameCtrl.text.trim().isEmpty && picked.name.isNotEmpty) {
        _nameCtrl.text = picked.name;
      }
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ctrl = ref.read(customerControllerProvider.notifier);

    if (_isEdit) {
      final ok = await ctrl.updateCustomer(
        widget.existing!.customerId,
        name: _nameCtrl.text.trim(),
        contact: _phoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        cityId: _selectedCityId,
        rate: num.tryParse(_rateCtrl.text.trim()),
        dispenser: int.tryParse(_dispenserCtrl.text.trim()),
        eventCustomer: _eventCustomer,
        gst: _gstCtrl.text.trim(),
      );
      if (!mounted) return;
      if (ok) {
        McToast.showSuccess(context, 'Customer updated');
        context.pop();
      } else {
        final err = ref.read(customerControllerProvider).error;
        if (err != null) McToast.showError(context, extractErrorMessage(err));
      }
      return;
    }

    final created = await ctrl.createCustomer(
      name: _nameCtrl.text.trim(),
      contact: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      cityId: _selectedCityId,
      rate: num.tryParse(_rateCtrl.text.trim()),
      balanceCan: int.tryParse(_balanceCtrl.text.trim()),
      dispenser: int.tryParse(_dispenserCtrl.text.trim()),
      deposit: num.tryParse(_depositCtrl.text.trim()),
      dueAmount: int.tryParse(_dueCtrl.text.trim()),
      eventCustomer: _eventCustomer,
      gst: _gstCtrl.text.trim(),
      routeId: _selectedRouteId,
      productId: _selectedProductId,
    );

    if (!mounted) return;
    if (created != null) {
      McToast.showSuccess(context, 'Customer added successfully!');
      final pin = created.temporaryPassword?.trim() ?? '';
      if (pin.isNotEmpty) {
        if (_shareOnWhatsApp) {
          final launched = await _sendWelcomeWhatsApp(created, pin);
          if (!launched && mounted) {
            McToast.showInfo(
              context,
              'WhatsApp is not installed on this device',
            );
          }
        }
        if (!mounted) return;
        await _showCredentialsDialog(created, pin);
      }
      if (!mounted) return;
      if (GoRouter.maybeOf(context)?.canPop() ?? false) {
        context.pop();
      } else {
        await Navigator.of(context).maybePop();
      }
    } else {
      final err = ref.read(customerControllerProvider).error;
      if (err != null) {
        await McToast.showPlanAwareError(
          context,
          error: err,
          message: extractErrorMessage(err),
        );
      }
    }
  }

  String _formatWhatsAppDigits(CustomerItem created) {
    final raw = (created.contact ?? _phoneCtrl.text.trim())
        .replaceAll(RegExp(r'\D'), '');
    if (raw.length == 10) {
      final code = created.contactCode.trim();
      return '${code.isNotEmpty ? code : '91'}$raw';
    }
    return raw;
  }

  String _buildWelcomeMessage(CustomerItem created, String pin) {
    final vendorName =
        ref.read(vendorProfileProvider).asData?.value.name.trim() ?? '';
    final shopName = vendorName.isNotEmpty ? vendorName : AppConstants.appName;
    final contact = (created.contact?.trim().isNotEmpty ?? false)
        ? created.contact!.trim()
        : _phoneCtrl.text.trim();
    return 'Hi ${created.name},\n'
        'Manage And Order Water jar delivery status from $shopName\n'
        'Download app now - ${AppConstants.playStoreUrl}\n'
        'ID: $contact\n'
        'Password: $pin\n'
        'Note - Once you login Update/Change Password';
  }

  Future<bool> _sendWelcomeWhatsApp(CustomerItem created, String pin) async {
    try {
      return await ref.read(launcherServiceProvider).openWhatsApp(
            phoneDigits: _formatWhatsAppDigits(created),
            message: _buildWelcomeMessage(created, pin),
          );
    } catch (_) {
      return false;
    }
  }

  Future<void> _showCredentialsDialog(CustomerItem created, String pin) async {
    final l10n = ref.read(l10nProvider);
    final contact = (created.contact?.trim().isNotEmpty ?? false)
        ? created.contact!.trim()
        : _phoneCtrl.text.trim();
    final message = _buildWelcomeMessage(created, pin);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.verified_user_outlined, color: AppColors.primaryBlue),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                l10n.tr(
                  'customer_credentials_title',
                  defaultValue: 'Customer Login Credentials',
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Share these login details with ${created.name}. The temporary PIN can be changed after first sign-in.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.skyTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryBlue.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr(
                      'login_id_mobile',
                      defaultValue: 'Login ID (Mobile)',
                    ),
                    style: Theme.of(ctx).textTheme.labelSmall,
                  ),
                  SelectableText(
                    contact,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.tr(
                      'temp_pin_password',
                      defaultValue: 'Temporary PIN / Password',
                    ),
                    style: Theme.of(ctx).textTheme.labelSmall,
                  ),
                  SelectableText(
                    pin,
                    style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 4,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: message));
              if (ctx.mounted) {
                McToast.showSuccess(
                  ctx,
                  l10n.tr(
                    'login_details_copied',
                    defaultValue: 'Login details copied',
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: Text(l10n.tr('copy_btn', defaultValue: 'Copy')),
          ),
          TextButton.icon(
            onPressed: () => _sendWelcomeWhatsApp(created, pin),
            icon: const Icon(Icons.chat_outlined, size: 18),
            label: Text(l10n.tr('whatsapp_btn', defaultValue: 'WhatsApp')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.tr('done_btn', defaultValue: 'Done')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final isLoading = ref.watch(customerControllerProvider).isLoading;
    final profileAsync = ref.watch(vendorProfileProvider);
    final productsAsync = ref.watch(productsListProvider);
    final routesAsync = ref.watch(routesListProvider);

    final vendorStateId = profileAsync.value?.stateId;
    final citiesAsync = vendorStateId != null
        ? ref.watch(citiesByStateProvider(vendorStateId))
        : null;

    return McScaffold(
      title: _isEdit
          ? 'Edit Customer'
          : l10n.tr('add_customer_182', defaultValue: 'Add Customer'),
      bottomWidget: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: McPrimaryButton(
                  label: _isEdit
                      ? l10n.tr('update_054', defaultValue: 'Update')
                      : l10n.tr('submit_043', defaultValue: 'Submit'),
                  icon: Icons.check_rounded,
                  isLoading: isLoading,
                  onPressed: _submit,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: McSecondaryButton(
                  label: l10n.tr('cancel_045', defaultValue: 'Cancel'),
                  onPressed: isLoading ? null : () => context.pop(),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xxl + 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.skyTint,
                child: Icon(
                  Icons.person_rounded,
                  size: 40,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tr(
                          'type_of_customer_068',
                          defaultValue: 'Customer Type',
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      RadioGroup<bool>(
                        groupValue: _eventCustomer,
                        onChanged: (v) {
                          if (v != null) setState(() => _eventCustomer = v);
                        },
                        child: Row(
                          children: [
                            Expanded(
                              child: RadioListTile<bool>(
                                contentPadding: EdgeInsets.zero,
                                value: false,
                                title: Text(
                                  l10n.tr(
                                    'normal_customer',
                                    defaultValue: 'Normal',
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: RadioListTile<bool>(
                                contentPadding: EdgeInsets.zero,
                                value: true,
                                title: Text(
                                  l10n.tr(
                                    'event_organiser_034',
                                    defaultValue: 'Event Organizer',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      McPhoneField(
                        controller: _phoneCtrl,
                        hintText: l10n.tr(
                          'enter_mobile_number',
                          defaultValue: 'Enter mobile number',
                        ),
                        countryCode:
                            '+${profileAsync.value?.contactCode ?? 91}',
                        onActionTap: _importFromContacts,
                        actionTooltip: l10n.tr(
                          'import_from_contacts',
                          defaultValue: 'Import from contacts',
                        ),
                        validator: (v) => Validators.phone(
                          v,
                          countryCode: profileAsync.value?.contactCode ?? 91,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _nameCtrl,
                        hintText: l10n.tr(
                          'enter_name',
                          defaultValue: 'Enter name',
                        ),
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) =>
                            Validators.requiredField(v, label: 'Name'),
                      ),
                      if (citiesAsync != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        citiesAsync.when(
                          data: (cities) {
                            final selected = cities
                                .where((c) => c.id == _selectedCityId)
                                .firstOrNull;
                            return McDropdownField<CityItem>(
                              hintText: 'Select city',
                              prefixIcon: Icons.location_on_outlined,
                              value: selected,
                              items: cities
                                  .map((c) => DropdownMenuItem(
                                      value: c, child: Text(c.name)))
                                  .toList(),
                              onChanged: (c) =>
                                  setState(() => _selectedCityId = c?.id),
                            );
                          },
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _addressCtrl,
                        hintText: 'Enter address',
                        prefixIcon: Icons.home_outlined,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _emailCtrl,
                        hintText: 'Enter email (optional)',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) =>
                            Validators.email(v, isRequired: false),
                      ),
                      if (!_isEdit) ...[
                        const SizedBox(height: AppSpacing.md),
                        productsAsync.when(
                          data: (res) {
                            final products = res.active;
                            if (products.isEmpty) {
                              return Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.warningBg,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusMd,
                                  ),
                                  border: Border.all(
                                    color: AppColors.warning
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.inventory_2_outlined,
                                      color: AppColors.warning,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        l10n.tr(
                                          'no_products_yet_hint',
                                          defaultValue:
                                              'No products yet. You can still save this customer and assign a product later.',
                                        ),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.controlNavy,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          ProductFormSheet.show(context),
                                      child: Text(
                                        l10n.tr(
                                          'add_product',
                                          defaultValue: 'Add Product',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            final selected = products
                                .where((p) => p.id == _selectedProductId)
                                .firstOrNull;
                            return McDropdownField<VendorProduct?>(
                              hintText: 'Select product (optional)',
                              prefixIcon: Icons.inventory_2_outlined,
                              value: selected,
                              items: [
                                const DropdownMenuItem<VendorProduct?>(
                                  value: null,
                                  child: Text('None (Assign later)'),
                                ),
                                ...products.map(
                                  (p) => DropdownMenuItem<VendorProduct?>(
                                    value: p,
                                    child: Text('${p.name} (₹${p.rate})'),
                                  ),
                                ),
                              ],
                              onChanged: (p) {
                                setState(() {
                                  _selectedProductId = p?.id;
                                  if (p != null) {
                                    _rateCtrl.text = '${p.rate}';
                                  } else {
                                    _rateCtrl.clear();
                                  }
                                });
                              },
                            );
                          },
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _rateCtrl,
                        hintText: l10n.tr(
                          'enter_bottle_rate',
                          defaultValue: 'Enter bottle rate',
                        ),
                        prefixIcon: Icons.star_border_rounded,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      McTextField(
                        controller: _balanceCtrl,
                        hintText: l10n.tr(
                          'balance_jar_of_previous_date_079',
                          defaultValue: 'Balance Jar of Previous Date',
                        ),
                        prefixIcon: Icons.balance_rounded,
                        readOnly: _isEdit,
                        suffixWidget: _isEdit
                            ? const Icon(
                                Icons.lock_outline_rounded,
                                size: 18,
                                color: AppColors.mutedText,
                              )
                            : null,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                      if (_isEdit) ...[
                        const SizedBox(height: AppSpacing.xs),
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          child: Text(
                            "Opening balance & previous due can't be changed once created.",
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.mutedText,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: McTextField(
                              controller: _dispenserCtrl,
                              hintText: l10n.tr(
                                'dispensers_hint',
                                defaultValue: 'Dispensers',
                              ),
                              prefixIcon: Icons.local_drink_outlined,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                            ),
                          ),
                          if (!_isEdit) ...[
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: McTextField(
                                controller: _depositCtrl,
                                hintText: l10n.tr(
                                  'deposit_hint',
                                  defaultValue: 'Deposit',
                                ),
                                prefixIcon: Icons.currency_rupee_rounded,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (!_isEdit) ...[
                        const SizedBox(height: AppSpacing.md),
                        routesAsync.when(
                          data: (routes) {
                            final selected = routes
                                .where((r) => r.routeId == _selectedRouteId)
                                .firstOrNull;
                            return McDropdownField<RouteItem>(
                              hintText: 'Assign to Route (optional)',
                              prefixIcon: Icons.alt_route_rounded,
                              value: selected,
                              items: routes
                                  .map((r) => DropdownMenuItem(
                                      value: r, child: Text(r.name)))
                                  .toList(),
                              onChanged: (r) =>
                                  setState(() => _selectedRouteId = r?.routeId),
                            );
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: McTextField(
                              controller: _dueCtrl,
                              hintText: 'Previous Due (opt.)',
                              prefixIcon: Icons.account_balance_wallet_outlined,
                              readOnly: _isEdit,
                              suffixWidget: _isEdit
                                  ? const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 18,
                                      color: AppColors.mutedText,
                                    )
                                  : null,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: McTextField(
                              controller: _gstCtrl,
                              hintText: 'GST No. (opt.)',
                              prefixIcon: Icons.receipt_long_outlined,
                            ),
                          ),
                        ],
                      ),
                      if (!_isEdit) ...[
                        const SizedBox(height: AppSpacing.md),
                        Material(
                          color: AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: AppColors.whatsappGreen.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CheckboxListTile(
                            value: _shareOnWhatsApp,
                            onChanged: (v) =>
                                setState(() => _shareOnWhatsApp = v ?? true),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            activeColor: AppColors.whatsappGreen,
                            title: const Text(
                              'Share login ID & temporary PIN on WhatsApp',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: const Text(
                              'Opens WhatsApp with auto-generated 4-digit PIN right after saving',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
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
    );
  }
}
