// Analytics is off here: no Firebase calls.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:your_app/core/fcm_services/analytics/analytics_service.dart';
import 'package:your_app/core/configs/config_reader.dart';
import 'package:your_app/core/routes/config_router.dart';
import 'package:your_app/core/storage/secure_storage_service.dart';
import 'package:your_app/core/storage/shared_preference_service.dart';

/// Records the names that the analytics observer would send.
class _Screens extends NavigatorObserver {
  final List<String?> names = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      names.add(route.settings.name);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('does nothing when the setting is off', () async {
    expect(ConfigReader.analyticsEnabled, isFalse);
    await AnalyticsService.initialize();
    expect(AnalyticsService.navigatorObservers, isEmpty);
    AnalyticsService.logLogin();
  });

  testWidgets('every screen has a fixed name', (tester) async {
    SharedPreferences.setMockInitialValues({'first_launch_done': true});
    FlutterSecureStorage.setMockInitialValues({});
    await SharedPreferenceService.init();
    await SecureStorageService.init();
    await SecureStorageService.saveTokens(accessToken: 'test');
    final screens = _Screens();
    final ready = ValueNotifier(true);
    addTearDown(ready.dispose);
    final router = ConfigRouter.createRouter(
      startupReady: ready,
      observers: [screens],
    );
    addTearDown(router.dispose);
    for (final route in router.configuration.routes.cast<GoRoute>()) {
      expect(route.name, matches(RegExp(r'^[a-z_]+$')), reason: route.path);
    }

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(screens.names, ['home']);
  });
}
