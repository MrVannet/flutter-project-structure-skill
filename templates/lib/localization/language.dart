import '../core/utils/app_globals.dart';
import 'english.dart';
import 'khmer.dart';

/// Translation registry. Keys must match `AppLanguage.supportedLocales`
/// (`en_US`, `km_KH`).
///
/// In widgets use `context.tr(key)` (ContextExtension) so the widget
/// rebuilds when the language changes. Use [Language.tr] outside widgets.
///
/// If the project already uses GetX, make this `extends Translations` with
/// `get keys => Language.keys` and use `'key'.tr` with `GetMaterialApp`.
class Language {
  static const Map<String, Map<String, String>> keys = {
    'en_US': trEN,
    'km_KH': trKM,
  };

  static const Map<String, String> _byLanguageCode = {
    'en': 'en_US',
    'km': 'km_KH',
  };

  /// Translation for [key], falling back to English, then to the key itself.
  /// `{name}` placeholders are replaced from [args]. [languageCode] defaults
  /// to the current app language.
  static String tr(
    String key, {
    Map<String, String>? args,
    String? languageCode,
  }) {
    final locale =
        _byLanguageCode[languageCode ?? AppGlobals.language] ?? 'en_US';
    var text = keys[locale]?[key] ?? trEN[key] ?? key;
    if (args != null) {
      for (final arg in args.entries) {
        text = text.replaceAll('{${arg.key}}', arg.value);
      }
    }
    return text;
  }
}
