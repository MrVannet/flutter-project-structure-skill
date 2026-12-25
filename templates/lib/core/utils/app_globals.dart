import 'package:flutter/material.dart';

/// Keep mutable global state here to the minimum.
class AppGlobals {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Current language code (`en` / `km`), set by `AppLanguage`.
  static String language = 'en';
}
