import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Debug-only logging. Never log tokens, passwords or request bodies.
class AppLogger {
  static void log(
    String message, {
    String name = 'APP',
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (kDebugMode) {
      developer.log(message, name: name, error: error, stackTrace: stackTrace);
    }
  }
}
