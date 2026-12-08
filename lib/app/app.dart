import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/install_telemetry_service.dart';
import '../../features/auth/providers/auth_providers.dart';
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
  @override
  void initState() {
    super.initState();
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
