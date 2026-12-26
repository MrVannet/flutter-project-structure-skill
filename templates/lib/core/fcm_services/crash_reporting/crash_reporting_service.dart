import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../../configs/config_reader.dart';
import '../../configs/firebase_setup.dart';

/// Sends uncaught errors to Firebase Crashlytics when `crashlytics_enabled` is
/// true. Only release builds report, so development errors stay local.
abstract class CrashReportingService {
  /// Call right after `ConfigReader.initialize()`, before other startup work.
  static Future<void> initialize() async {
    if (!ConfigReader.crashlyticsEnabled) return;
    await FirebaseSetup.ensureInitialized();
    final crashlytics = FirebaseCrashlytics.instance;
    // Native collection is off by default (AndroidManifest.xml, Info.plist).
    // The device remembers this value, so debug builds must turn it off again.
    await crashlytics.setCrashlyticsCollectionEnabled(kReleaseMode);
    if (!kReleaseMode) return;
    installHandlers(
      (error, stack) => crashlytics.recordError(
        error,
        stack,
        fatal: true,
        printDetails: false,
      ),
    );
  }

  /// Catches errors from the Flutter framework and uncaught async errors.
  @visibleForTesting
  static void installHandlers(
    Future<void> Function(String error, StackTrace? stack) report,
  ) {
    void send(Object error, StackTrace? stack) =>
        // A failed report must not raise another uncaught error.
        unawaited(report(describe(error), stack).catchError((_) {}));

    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      if (!details.silent) send(details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      send(error, stack);
      // Not handled here: the platform still prints it.
      return false;
    };
  }

  /// The error text that is sent. These types can quote a request URL or a
  /// response body, so only their kind is kept.
  @visibleForTesting
  static String describe(Object error) => switch (error) {
    DioException(:final type, :final response) =>
      'DioException: ${type.name}, status ${response?.statusCode}',
    FormatException() => 'FormatException (details removed)',
    _ => error.toString(),
  };
}
