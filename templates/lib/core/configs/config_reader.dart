import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show appFlavor;

import 'environment.dart';

/// Typed access to the per-environment config.
///
/// Values come from the JSON file passed with `--dart-define-from-file` and
/// are compiled into the app. Only the selected file is compiled in, but its
/// values can still be extracted from the build: never put secrets in it.
abstract class ConfigReader {
  static const String _host = String.fromEnvironment('host');
  static const String _rootApi = String.fromEnvironment('root_api');
  static const String _envKey = String.fromEnvironment('env_key');

  static const bool fcmEnabled = bool.fromEnvironment('fcm_enabled');
  static const bool crashlyticsEnabled = bool.fromEnvironment('crashlytics_enabled');
  static const bool analyticsEnabled = bool.fromEnvironment('analytics_enabled');
  static const bool performanceEnabled = bool.fromEnvironment('performance_enabled');
  static const String firebaseProjectId = String.fromEnvironment('firebase_project_id');
  static const String firebaseAndroidAppId = String.fromEnvironment('firebase_android_app_id');
  static const String firebaseIosAppId = String.fromEnvironment('firebase_ios_app_id');

  static Environment? _env;

  /// Checks that a config file was passed. Call first in `main()`.
  static void initialize({Environment? expectedEnvironment}) {
    _env = null;
    final missing = [
      if (_host.isEmpty) 'host',
      if (_rootApi.isEmpty) 'root_api',
      if (_envKey.isEmpty) 'env_key',
    ];
    if (missing.isNotEmpty) {
      throw StateError(
        'Missing config keys: ${missing.join(', ')}. Run with '
        '--dart-define-from-file=lib/core/configs/<env>_config.json',
      );
    }
    final selected = Environment.values.firstWhere(
      (e) => e.name == _envKey || e.nativeFlavor == _envKey,
      orElse: () => throw StateError(
        'Unknown env_key "$_envKey"; expected sit, uat, preprod or production/prod',
      ),
    );
    if (expectedEnvironment != null && expectedEnvironment != selected) {
      throw StateError('Dart entrypoint does not match config environment');
    }
    if ((expectedEnvironment != null || appFlavor != null ||
        selected == Environment.production || fcmEnabled || crashlyticsEnabled ||
        analyticsEnabled || performanceEnabled) &&
        appFlavor != selected.nativeFlavorFor(
          android: !kIsWeb && defaultTargetPlatform == TargetPlatform.android)) {
      throw StateError('Native flavor does not match Dart environment');
    }
    _env = selected;
  }

  static Environment get env {
    final env = _env;
    if (env == null) {
      throw StateError('ConfigReader.initialize() must be called first');
    }
    return env;
  }

  static String host() => _host;
  static String rootApi() => _rootApi;
  static String envKey() => _envKey;
}
