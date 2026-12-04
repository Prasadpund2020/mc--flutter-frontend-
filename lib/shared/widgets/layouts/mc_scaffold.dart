import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_drawer_provider.dart';
import '../../../app/router/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/connectivity_service.dart';
import 'mc_wave_header.dart';

/// Standard inner screen scaffold with curved blue header and offline awareness.
class McScaffold extends ConsumerStatefulWidget {
  const McScaffold({
    super.key,
    required this.title,
    required this.body,
    this.leading,
    this.actions = const [],
    this.headerBottomChild,
    this.drawer,
    this.enableDrawer = false,
    this.bottomWidget,
    this.floatingActionButton,
    this.scaffoldKey,
  });

  final String title;
  final Widget body;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? headerBottomChild;
  final Widget? drawer;
  final bool enableDrawer;
  final Widget? bottomWidget;
  final Widget? floatingActionButton;
  final GlobalKey<ScaffoldState>? scaffoldKey;

  @override
  ConsumerState<McScaffold> createState() => _McScaffoldState();
}

class _McScaffoldState extends ConsumerState<McScaffold> {
  final _internalScaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final isOnline = ref.watch(connectivityStreamProvider).value ?? true;
    final effectiveKey = widget.scaffoldKey ?? _internalScaffoldKey;
    final hasSharedDrawer = widget.drawer == null && widget.enableDrawer;
    final effectiveDrawer = widget.drawer ??
        (hasSharedDrawer
            ? ref.watch(appDrawerBuilderProvider)(context, effectiveKey)
            : null);
    final effectiveLeading = widget.leading ??
        (effectiveDrawer != null
            ? IconButton(
                tooltip: 'Menu',
                icon: const Icon(Icons.menu_rounded, color: AppColors.surface),
                onPressed: () => effectiveKey.currentState?.openDrawer(),
              )
            : null);

    final scaffold = Scaffold(
      key: effectiveKey,
      backgroundColor: AppColors.background,
      drawer: effectiveDrawer,
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: widget.bottomWidget,
      body: Column(
        children: [
          McWaveAppBar(
            title: widget.title,
            leading: effectiveLeading,
            actions: widget.actions,
            bottomChild: widget.headerBottomChild,
          ),
          if (!isOnline)
            Container(
              width: double.infinity,
              color: AppColors.warningBg,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs + 2,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_off_rounded, size: 16, color: AppColors.warning),
                  SizedBox(width: AppSpacing.sm),
                  Text(
                    'Offline — changes may not sync until reconnected',
                    style: TextStyle(
                      color: AppColors.controlNavy,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(child: widget.body),
        ],
      ),
    );

    if (!hasSharedDrawer) return scaffold;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (effectiveKey.currentState?.isDrawerOpen ?? false) {
          effectiveKey.currentState?.closeDrawer();
          return;
        }
        final router = GoRouter.maybeOf(context);
        if (router != null && router.canPop()) {
          router.pop();
        } else {
          router?.go(RouteNames.customersPath);
        }
      },
      child: scaffold,
    );
  }
}
