import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show NavigatorObserver;

import '../../configs/config_reader.dart';
import '../../configs/environment.dart';
import '../../configs/firebase_setup.dart';

/// Sends screen views and events to Google Analytics when `analytics_enabled`
/// is true. When it is false, every method does nothing.
///
/// Never send personal data: no names, email addresses, usernames, tokens or
/// text the user typed (such as a search).
abstract class AnalyticsService {
  static FirebaseAnalytics? _analytics;

  /// Call after `ConfigReader.initialize()`, before the router is created.
  static Future<void> initialize() async {
    if (!ConfigReader.analyticsEnabled) return;
    await FirebaseSetup.ensureInitialized();
    final analytics = FirebaseAnalytics.instance;
    // Native collection is off by default (AndroidManifest.xml, Info.plist).
    // Outside SIT only release builds are counted, so that development does not
    // mix with real use. The device remembers this value.
    final collect = kReleaseMode || ConfigReader.env == Environment.sit;
    await analytics.setAnalyticsCollectionEnabled(collect);
    if (collect) _analytics = analytics;
  }

  /// Reports each screen under its route name in `config_router.dart`.
  static List<NavigatorObserver> get navigatorObservers => [
    if (_analytics case final analytics?)
      FirebaseAnalyticsObserver(analytics: analytics),
  ];

  static void logLogin() =>
      _send((analytics) => analytics.logLogin(loginMethod: 'password'));

  /// Analytics must never delay or break the app.
  static void _send(Future<void> Function(FirebaseAnalytics) event) {
    final analytics = _analytics;
    if (analytics == null) return;
    unawaited(event(analytics).catchError((_) {}));
  }
}
