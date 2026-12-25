import 'package:shared_preferences/shared_preferences.dart';

/// Static wrapper over shared_preferences. Call [init] in `main()`.
///
/// shared_preferences is not encrypted: store only non-sensitive settings
/// here. Tokens live in SecureStorageService.
class SharedPreferenceService {
  static SharedPreferences? _prefs;

  static const String _keyLanguage = 'language';
  static const String _keyFirstLaunchDone = 'first_launch_done';

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static SharedPreferences get _instance {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('SharedPreferenceService.init() must be called first');
    }
    return prefs;
  }

  // Language
  static String getAppLanguage() => _instance.getString(_keyLanguage) ?? 'en';

  static Future<bool> setAppLanguage(String languageCode) =>
      _instance.setString(_keyLanguage, languageCode);

  // First launch (used by SecureStorageService to clear Keychain data that
  // survives an uninstall on iOS)
  static bool isFirstLaunch() =>
      !(_instance.getBool(_keyFirstLaunchDone) ?? false);

  static Future<bool> setFirstLaunchDone() =>
      _instance.setBool(_keyFirstLaunchDone, true);
}
