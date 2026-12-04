import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/models/product_models.dart';
import '../providers/product_providers.dart';

/// Add / Edit Product bottom sheet matching `product.html` modal fields.
class ProductFormSheet extends ConsumerStatefulWidget {
  const ProductFormSheet({super.key, this.existing});

  final VendorProduct? existing;

  static Future<void> show(
    BuildContext context, {
    VendorProduct? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
      ),
      builder: (_) => ProductFormSheet(existing: existing),
    );
  }

  @override
  ConsumerState<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _mrpCtrl;
  late final TextEditingController _stockCtrl;

  int? _unitId;
  bool _defaultProduct = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _rateCtrl = TextEditingController(text: p != null ? '${p.rate}' : '');
    _mrpCtrl = TextEditingController(text: p != null && p.mrp > 0 ? '${p.mrp}' : '');
    _stockCtrl = TextEditingController();
    _unitId = p?.unitId;
    _defaultProduct = p?.defaultProduct ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _rateCtrl.dispose();
    _mrpCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_unitId == null) {
      McToast.showError(context, 'Please select a unit');
      return;
    }

    final ctrl = ref.read(productControllerProvider.notifier);
    final rate = num.parse(_rateCtrl.text.trim());
    final mrp = _mrpCtrl.text.trim().isNotEmpty
        ? num.tryParse(_mrpCtrl.text.trim())
        : null;

    bool ok;
    if (_isEdit) {
      ok = await ctrl.updateProduct(
        widget.existing!.id,
        name: _nameCtrl.text.trim(),
        unitId: _unitId,
        rate: rate,
        mrp: mrp,
        defaultProduct: _defaultProduct,
      );
    } else {
      ok = await ctrl.createProduct(
        name: _nameCtrl.text.trim(),
        unitId: _unitId!,
        rate: rate,
        mrp: mrp,
        defaultProduct: _defaultProduct,
        initialStock: int.tryParse(_stockCtrl.text.trim()),
      );
    }

    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      McToast.showSuccess(
        context,
        _isEdit ? 'Product updated' : 'Product added successfully',
      );
    } else {
      final err = ref.read(productControllerProvider).error;
      if (err != null) {
        await McToast.showPlanAwareError(
          context,
          error: err,
          message: extractErrorMessage(err),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final unitsAsync = ref.watch(productUnitsProvider);
    final isLoading = ref.watch(productControllerProvider).isLoading;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        bottomInset + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _isEdit
                    ? 'Edit Product'
                    : l10n.tr('add_product_190', defaultValue: 'Add Product'),
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              unitsAsync.when(
                data: (units) {
                  final activeUnit =
                      units.where((u) => u.id == _unitId).firstOrNull;
                  return McDropdownField<ProductUnit>(
                    hintText: l10n.tr(
                      'select_unit_059',
                      defaultValue: 'Select Unit',
                    ),
                    prefixIcon: Icons.straighten_rounded,
                    value: activeUnit,
                    items: units
                        .map((u) => DropdownMenuItem(value: u, child: Text(u.name)))
                        .toList(),
                    onChanged: (u) => setState(() => _unitId = u?.id),
                    validator: (u) => u == null ? 'Unit is required' : null,
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (err, _) => Text(extractErrorMessage(err)),
              ),
              const SizedBox(height: AppSpacing.md),
              McTextField(
                controller: _nameCtrl,
                hintText: l10n.tr(
                  'product_name_055',
                  defaultValue: 'Product Name',
                ),
                prefixIcon: Icons.local_drink_outlined,
                validator: (v) =>
                    Validators.requiredField(v, label: 'Product name'),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: McTextField(
                      controller: _rateCtrl,
                      hintText: l10n.tr('rate_056', defaultValue: 'Rate'),
                      prefixIcon: Icons.currency_rupee_rounded,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        final n = num.tryParse(v?.trim() ?? '');
                        if (n == null || n < 0) return 'Enter valid rate';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: McTextField(
                      controller: _mrpCtrl,
                      hintText: 'Pur. Rate / MRP',
                      prefixIcon: Icons.price_change_outlined,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              if (!_isEdit) ...[
                const SizedBox(height: AppSpacing.md),
                McTextField(
                  controller: _stockCtrl,
                  hintText: 'Initial Stock (Optional)',
                  prefixIcon: Icons.inventory_2_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primaryBlue,
                title: Text(
                  l10n.tr(
                    'set_as_default_product_062',
                    defaultValue: 'Set as Default Product',
                  ),
                ),
                value: _defaultProduct,
                onChanged: (v) => setState(() => _defaultProduct = v),
              ),
              const SizedBox(height: AppSpacing.md),
              McPrimaryButton(
                label: _isEdit
                    ? l10n.tr('update_054', defaultValue: 'Update')
                    : l10n.tr('submit_043', defaultValue: 'Submit'),
                isLoading: isLoading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
