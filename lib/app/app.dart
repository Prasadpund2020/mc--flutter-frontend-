import '../core/services/pending_save.dart';
import '../shared/widgets/pending_save_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/install_telemetry_service.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../core/services/connectivity_service.dart';
import '../core/services/data_changes.dart';
import 'config/app_constants.dart';
import 'router/app_router.dart';
import 'router/session_notifier.dart';
import 'theme/app_theme.dart';

/// Root widget for the Monthly Cards Flutter application.
class MonthlyCardsApp extends ConsumerStatefulWidget {
  const MonthlyCardsApp({super.key});

  @override
  ConsumerState<MonthlyCardsApp> createState() => _MonthlyCardsAppState();
}

class _MonthlyCardsAppState extends ConsumerState<MonthlyCardsApp> {
  late final AppLifecycleListener _lifecycle;
  bool _backgrounded = false;

  void _revalidate() {
    if (ref.read(sessionProvider).isAuthenticated) {
      ref.invalidate(changeProvider(Change.resume));
      ref.read(pendingSaveProvider)?.recover();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _backgrounded = true,
      onResume: () {
        if (_backgrounded) _revalidate();
        _backgrounded = false;
      },
    );
    ref.listenManual(connectivityStreamProvider, (previous, next) {
      if (previous?.value == false && next.value == true) _revalidate();
    });
    Future.microtask(() async {
      await ref.read(sessionProvider.notifier).hydrate();
      final session = ref.read(sessionProvider);
      final telemetry = ref.read(installTelemetryServiceProvider);
      if (session.isAuthenticated) {
        await telemetry.linkSessionIfNeeded(session);
        await ref
            .read(authControllerProvider.notifier)
            .refreshVendorUsageSilently();
      } else {
        await telemetry.trackFirstOpenIfNeeded();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final localeState = ref.watch(localeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      builder: (context, child) => PendingSaveOverlay(child: child!),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      locale: localeState.locale,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('hi'),
        Locale('mr'),
        Locale('gu'),
        Locale('kn'),
        Locale('ta'),
        Locale('te'),
      ],
    );
  }
}
