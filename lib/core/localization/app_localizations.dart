import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/local_prefs_service.dart';

/// Metadata for each supported app language (matching `d:\MonthlyCards` i18n).
class SupportedLanguage {
  const SupportedLanguage({
    required this.code,
    required this.englishName,
    required this.nativeName,
  });

  final String code;
  final String englishName;
  final String nativeName;
}

const List<SupportedLanguage> kSupportedLanguages = [
  SupportedLanguage(code: 'en', englishName: 'English', nativeName: 'English'),
  SupportedLanguage(code: 'hi', englishName: 'Hindi', nativeName: 'हिन्दी'),
  SupportedLanguage(code: 'mr', englishName: 'Marathi', nativeName: 'मराठी'),
  SupportedLanguage(code: 'gu', englishName: 'Gujarati', nativeName: 'ગુજરાતી'),
  SupportedLanguage(code: 'ta', englishName: 'Tamil', nativeName: 'தமிழ்'),
  SupportedLanguage(code: 'te', englishName: 'Telugu', nativeName: 'తెలుగు'),
  SupportedLanguage(code: 'kn', englishName: 'Kannada', nativeName: 'ಕನ್ನಡ'),
];

/// Runtime JSON i18n store backed by `assets/i18n/*.json` with English fallback.
class AppLocalizations {
  AppLocalizations({
    required this.languageCode,
    required Map<String, String> activeStrings,
    required Map<String, String> fallbackStrings,
  })  : _active = activeStrings,
        _fallback = fallbackStrings;

  final String languageCode;
  final Map<String, String> _active;
  final Map<String, String> _fallback;

  static final RegExp _htmlTagRegex = RegExp(r'<[^>]+>');

  /// Translates [key], stripping legacy HTML tags like `<br>` and falling back to English or [defaultValue].
  String tr(String key, {String? defaultValue}) {
    final raw = _active[key] ?? _fallback[key] ?? defaultValue ?? key;
    return raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
        .replaceAll(_htmlTagRegex, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static Future<AppLocalizations> load(String languageCode) async {
    final normalized = kSupportedLanguages.any((l) => l.code == languageCode)
        ? languageCode
        : 'en';

    final enMap = await _loadCatalog('en');
    final activeMap = normalized == 'en' ? enMap : await _loadCatalog(normalized);

    return AppLocalizations(
      languageCode: normalized,
      activeStrings: activeMap,
      fallbackStrings: enMap,
    );
  }

  static Future<Map<String, String>> _loadCatalog(String code) async {
    try {
      final raw = await rootBundle.loadString('assets/i18n/$code.json');
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const {};

      final out = <String, String>{};
      for (final entry in decoded.entries) {
        if (entry.key == '_meta') continue;
        if (entry.value != null) {
          out[entry.key] = entry.value.toString();
        }
      }
      return out;
    } catch (_) {
      return const {};
    }
  }
}

class LocaleState {
  const LocaleState({
    required this.locale,
    required this.l10n,
  });

  final Locale locale;
  final AppLocalizations l10n;
}

class LocaleNotifier extends Notifier<LocaleState> {
  @override
  LocaleState build() {
    final savedCode = ref.read(localPrefsProvider).getLanguageCode();
    final safeCode = kSupportedLanguages.any((l) => l.code == savedCode)
        ? savedCode
        : 'en';

    // Schedule async asset hydration immediately after synchronous build.
    Future.microtask(() => _loadCode(safeCode));

    return LocaleState(
      locale: Locale(safeCode),
      l10n: AppLocalizations(
        languageCode: safeCode,
        activeStrings: const {},
        fallbackStrings: const {},
      ),
    );
  }

  Future<void> setLanguage(String code) async {
    await ref.read(localPrefsProvider).setLanguageCode(code);
    await _loadCode(code);
  }

  Future<void> _loadCode(String code) async {
    final loaded = await AppLocalizations.load(code);
    if (!ref.mounted) return;
    state = LocaleState(
      locale: Locale(loaded.languageCode),
      l10n: loaded,
    );
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, LocaleState>(
  LocaleNotifier.new,
);

/// Convenient watch helper for widgets.
final l10nProvider = Provider<AppLocalizations>(
  (ref) => ref.watch(localeProvider).l10n,
);
