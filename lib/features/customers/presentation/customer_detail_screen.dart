import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../app/router/route_names.dart';
import '../../../app/router/session_notifier.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/services/launcher_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../../auth/providers/auth_providers.dart';
import '../../products/data/models/product_models.dart';
import '../../products/providers/product_providers.dart';
import '../data/models/customer_models.dart';
import '../providers/customer_providers.dart';

/// Customer Detail screen: summary KPIs, Call/WhatsApp, QR Code, & Assigned Products.
class CustomerDetailScreen extends ConsumerWidget {
  const CustomerDetailScreen({super.key, required this.customerId});

  final int customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(sessionProvider).role;
    final customerAsync = ref.watch(customerDetailProvider(customerId));
    final productsAsync = ref.watch(customerProductsProvider(customerId));

    return McScaffold(
      title: customerAsync.value?.name ?? 'Customer Details',
      actions: [
        if (role == AppUserRole.vendor && customerAsync.hasValue)
          IconButton(
            tooltip: 'Edit Customer',
            icon: const Icon(Icons.edit_outlined, color: AppColors.surface),
            onPressed: () => context.push(
              RouteNames.addCustomerPath,
              extra: customerAsync.value,
            ),
          ),
        IconButton(
          tooltip: 'Customer QR Code',
          icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.surface),
          onPressed: () => _showQrDialog(context, ref),
        ),
      ],
      body: customerAsync.when(
        loading: () => const McLoadingShimmer(itemCount: 4, itemHeight: 90),
        error: (err, _) => McErrorView(
          message: extractErrorMessage(err),
          onRetry: () => ref.invalidate(customerDetailProvider(customerId)),
        ),
        data: (customer) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _HeaderCard(customer: customer, role: role),
            const SizedBox(height: AppSpacing.md),
            if (customer.summary != null) ...[
              Row(
                children: [
                  Expanded(
                    child: McKpiCard(
                      label: 'Bottle Bal.',
                      value: '${customer.summary!.bottleBalance}',
                      icon: Icons.water_drop_outlined,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: McKpiCard(
                      label: switch (customer.summary!.paymentStatus) {
                        'advance' => 'Advance',
                        'settled' => 'Settled',
                        _ => 'Due',
                      },
                      value:
                          Formatters.currency(customer.summary!.paymentBalance),
                      icon: Icons.currency_rupee_rounded,
                      accentColor: switch (customer.summary!.paymentStatus) {
                        'advance' => AppColors.activeGreen,
                        'settled' => AppColors.mutedText,
                        _ => AppColors.warning,
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Row(
              children: [
                Expanded(
                  child: McPrimaryButton(
                    label: 'View Cards',
                    icon: Icons.calendar_view_month_rounded,
                    onPressed: () => context.push(
                      '${RouteNames.customerCardsPath}?id=$customerId',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: McSecondaryButton(
                    label: 'Payments',
                    icon: Icons.payments_outlined,
                    onPressed: () => context.push(
                      '${RouteNames.customerPaymentHistoryPath}?id=$customerId',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Assigned Products',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (role == AppUserRole.vendor)
                          TextButton.icon(
                            onPressed: () => _showAssignProductDialog(
                              context,
                              ref,
                              customerId,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Assign'),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    productsAsync.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (err, _) => Text(extractErrorMessage(err)),
                      data: (items) {
                        if (items.isEmpty) {
                          return const Text('No products assigned yet.');
                        }
                        return Column(
                          children: items
                              .map(
                                (item) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const CircleAvatar(
                                    backgroundColor: AppColors.skyTint,
                                    child: Icon(
                                      Icons.inventory_2_outlined,
                                      color: AppColors.primaryBlue,
                                      size: 18,
                                    ),
                                  ),
                                  title: Text(item.productName),
                                  subtitle: Text(
                                    'Rate: ${Formatters.currency(item.rate)} • Bal: ${item.balance} • Disp: ${item.dispenser}',
                                  ),
                                  trailing: role == AppUserRole.vendor
                                      ? IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: AppColors.danger,
                                            size: 20,
                                          ),
                                          onPressed: () => ref
                                              .read(customerControllerProvider
                                                  .notifier)
                                              .removeProduct(
                                                customerId: customerId,
                                                assignmentId: item.assignmentId,
                                              ),
                                        )
                                      : null,
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (role == AppUserRole.vendor) ...[
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: McSecondaryButton(
                      label: customer.isActive ? 'Suspend' : 'Activate',
                      icon: customer.isActive
                          ? Icons.pause_circle_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      onPressed: () async {
                        final ok = await ref
                            .read(customerControllerProvider.notifier)
                            .updateStatus(
                              customerId: customerId,
                              status: customer.isActive ? 'suspend' : 'active',
                            );
                        if (context.mounted && ok) {
                          McToast.showSuccess(
                            context,
                            customer.isActive
                                ? 'Customer suspended'
                                : 'Customer activated',
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: McSecondaryButton(
                      label: 'Remove',
                      icon: Icons.delete_outline_rounded,
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Remove Customer'),
                            content: Text(
                              'Do you want to remove "${customer.name}" from your list?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('No'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.danger,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Yes'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true || !context.mounted) return;
                        final ok = await ref
                            .read(customerControllerProvider.notifier)
                            .updateStatus(
                              customerId: customerId,
                              status: 'removed',
                            );
                        if (context.mounted && ok) {
                          McToast.showSuccess(context, 'Customer removed');
                          context.pop();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showQrDialog(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        var isSharing = false;
        String? shareError;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => Consumer(
            builder: (ctx, dialogRef, _) {
              final qrAsync = dialogRef.watch(customerQrProvider(customerId));
              return AlertDialog(
                title: const Text('Customer QR Code'),
                content: SizedBox(
                  width: 240,
                  child: qrAsync.when(
                    loading: () => const SizedBox(
                      height: 180,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (err, _) => Text(extractErrorMessage(err)),
                    data: (qr) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        QrImageView(
                          data: qr.qrPayload,
                          version: QrVersions.auto,
                          size: 190,
                          backgroundColor: AppColors.surface,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          qr.customerName,
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        Text(
                          qr.qrPayload,
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                        if (shareError != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            shareError!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                actions: [
                  if (qrAsync.hasValue)
                    TextButton.icon(
                      onPressed: isSharing
                          ? null
                          : () async {
                              final qr = qrAsync.value!;
                              final displayName = qr.customerName.trim().isNotEmpty
                                  ? qr.customerName.trim()
                                  : 'Customer #${qr.customerId}';
                              setDialogState(() {
                                isSharing = true;
                                shareError = null;
                              });
                              try {
                                await dialogRef
                                    .read(fileDownloadServiceProvider)
                                    .shareQrCardImage(
                                      qrData: qr.qrPayload,
                                      title: displayName,
                                      subtitle:
                                          'ID: ${qr.customerId} • ${qr.qrPayload}',
                                      filename:
                                          'customer_qr_${qr.customerId}.png',
                                      shareText:
                                          'Monthly Cards QR for $displayName: ${qr.qrPayload}',
                                    );
                              } catch (err) {
                                if (ctx.mounted) {
                                  setDialogState(() {
                                    shareError = extractErrorMessage(err);
                                  });
                                }
                              } finally {
                                if (ctx.mounted) {
                                  setDialogState(() => isSharing = false);
                                }
                              }
                            },
                      icon: isSharing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.share_rounded),
                      label: Text(isSharing ? 'Sharing...' : 'Share'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _showAssignProductDialog(
    BuildContext context,
    WidgetRef ref,
    int customerId,
  ) async {
    final subscription = ProviderScope.containerOf(context, listen: false)
        .listen(productsListProvider.future, (_, _) {});
    final List<VendorProduct> products;
    try {
      products = (await subscription.read()).active;
    } catch (error) {
      if (context.mounted) McToast.showError(context, extractErrorMessage(error));
      return;
    } finally {
      subscription.close();
    }
    if (!context.mounted) return;
    if (products.isEmpty) {
      McToast.showInfo(context, 'Add products in My Products first.');
      return;
    }

    final result = await showDialog<({int productId, num rate})>(
      context: context,
      builder: (ctx) => _AssignProductDialog(products: products),
    );

    if (result != null && context.mounted) {
      final ok = await ref.read(customerControllerProvider.notifier).assignProduct(
            customerId: customerId,
            productId: result.productId,
            rate: result.rate,
          );
      if (!ok && context.mounted) {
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
  }
}

class _HeaderCard extends ConsumerWidget {
  const _HeaderCard({required this.customer, required this.role});

  final CustomerItem customer;
  final AppUserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final launcher = ref.read(launcherServiceProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.skyTint,
                  child: Text(
                    Formatters.initials(customer.name),
                    style: const TextStyle(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(customer.name, style: textTheme.titleLarge),
                      Text(
                        customer.eventCustomer
                            ? 'Event Organizer'
                            : 'Regular Customer',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                McStatusBadge(
                  label: customer.isActive ? 'Active' : 'Suspended',
                  tone: customer.isActive
                      ? McBadgeTone.active
                      : McBadgeTone.suspended,
                ),
              ],
            ),
            if (customer.address.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 16, color: AppColors.mutedText),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      [
                        customer.address,
                        if (customer.cityName != null) customer.cityName!,
                      ].join(', '),
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ],
            if (customer.contact != null && customer.contact!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: McSecondaryButton(
                      label: Formatters.indianPhone(customer.contact),
                      icon: Icons.phone_rounded,
                      softFill: true,
                      height: 40,
                      onPressed: () => launcher.callPhone(customer.contact!),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  McSecondaryButton(
                    label: 'WhatsApp',
                    icon: Icons.chat_outlined,
                    height: 40,
                    onPressed: () => launcher.openWhatsApp(
                      phoneDigits: '${customer.contactCode}${customer.contact}',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}


class _AssignProductDialog extends StatefulWidget {
  const _AssignProductDialog({required this.products});

  final List<VendorProduct> products;

  @override
  State<_AssignProductDialog> createState() => _AssignProductDialogState();
}

class _AssignProductDialogState extends State<_AssignProductDialog> {
  late VendorProduct _selected = widget.products.first;
  late final TextEditingController _rateCtrl =
      TextEditingController(text: '${_selected.rate}');

  @override
  void dispose() {
    _rateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Assign Product'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          McDropdownField<VendorProduct>(
            hintText: 'Select Product',
            value: _selected,
            items: widget.products
                .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                .toList(),
            onChanged: (p) {
              if (p == null) return;
              setState(() {
                _selected = p;
                _rateCtrl.text = '${p.rate}';
              });
            },
          ),
          const SizedBox(height: AppSpacing.md),
          McTextField(
            controller: _rateCtrl,
            hintText: 'Customer Rate',
            prefixIcon: Icons.currency_rupee_rounded,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final rate =
                num.tryParse(_rateCtrl.text.trim()) ?? _selected.rate;
            Navigator.pop(context, (productId: _selected.id, rate: rate));
          },
          child: const Text('Assign'),
        ),
      ],
    );
  }
}
