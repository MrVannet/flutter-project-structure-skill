import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../storage/shared_preference_service.dart';
import 'app_globals.dart';

class AppLanguage {
  static const String defaultLang = 'en';
  static const Locale english = Locale('en', 'US');
  static const Locale khmer = Locale('km', 'KH');
  static const List<Locale> supportedLocales = [english, khmer];

  /// Current locale. `MaterialApp` listens to it, so [setLanguage] rebuilds
  /// the app in the new language.
  static final ValueNotifier<Locale> locale = ValueNotifier(english);

  /// Applies the saved language. Call in `main()` after
  /// `SharedPreferenceService.init()` and `initializeDateFormatting()`.
  static void init() => _apply(getLanguageCode());

  /// Saved language code (`en` / `km`).
  static String getLanguageCode() {
    try {
      return _normalize(SharedPreferenceService.getAppLanguage());
    } catch (_) {
      return defaultLang;
    }
  }

  static Locale getLocale() => locale.value;

  /// Saves and applies a language code (`en` / `km`).
  static Future<void> setLanguage(String languageCode) async {
    final code = _normalize(languageCode);
    if (!await SharedPreferenceService.setAppLanguage(code)) {
      throw StateError('Unable to save application language');
    }
    _apply(code);
  }

  /// A supported language code, or [defaultLang]. `kh` is accepted for
  /// values saved by older versions.
  static String _normalize(String code) {
    final lang = code == 'kh' ? 'km' : code;
    final supported = supportedLocales.any((l) => l.languageCode == lang);
    return supported ? lang : defaultLang;
  }

  static void _apply(String code) {
    final next = supportedLocales.firstWhere(
      (l) => l.languageCode == code,
      orElse: () => english,
    );
    AppGlobals.language = next.languageCode;
    Intl.defaultLocale = next.toString();
    locale.value = next;
  }
}
