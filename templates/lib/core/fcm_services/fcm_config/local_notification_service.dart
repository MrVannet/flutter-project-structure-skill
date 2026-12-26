import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../localization/language.dart';
import '../../utils/helpers/app_logger.dart';

/// Shows a push as a phone notification while the app is open. The system does
/// that itself in the background, so never call [show] from the background
/// handler: the user would see the push twice.
class LocalNotificationService {
  /// Pushes shown by Firebase use the same channel and icon: keep both equal to
  /// the `default_notification_*` values in AndroidManifest.xml. Android fixes
  /// a channel's importance and sound when it is created; use a new id to
  /// change them.
  static const String channelId = 'general_notifications';
  static const String _icon = 'ic_notification';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  void Function(Map<String, dynamic> data)? _onTap;
  bool _ready = false;
  // Continues from the clock, so a restart does not replace older ones.
  int _nextId = DateTime.now().millisecondsSinceEpoch ~/ 1000;

  /// Call once at startup, after `AppLanguage.init()`. [onTap] receives the
  /// push's data. The app still starts if this fails.
  Future<void> initialize({
    required void Function(Map<String, dynamic> data) onTap,
  }) async {
    _onTap = onTap;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_icon),
          // FcmService asks for permission, after sign-in.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: _tapped,
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            AndroidNotificationChannel(
              channelId,
              Language.tr('notifications'),
              importance: Importance.high, // pops up over other apps
            ),
          );
      _ready = true;
      // The tap that started the app, if it was closed.
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && response != null) {
        _tapped(response);
      }
    } catch (_) {
      AppLogger.log('Local notifications unavailable');
    }
  }

  Future<void> show({
    required String title,
    required String body,
    Map<String, dynamic> data = const {},
  }) async {
    if (!_ready) return;
    try {
      await _plugin.show(
        id: _nextId++ & 0x7fffffff, // Android ids are 32-bit
        title: title.isEmpty ? null : title,
        body: body.isEmpty ? null : body,
        payload: jsonEncode(data),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            Language.tr('notifications'),
            importance: Importance.high,
            priority: Priority.high,
            // Long text can be expanded instead of being cut to one line.
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (_) {
      // Do not log the error: it may contain the message.
      AppLogger.log('Could not show a notification');
    }
  }

  /// Removes the app's notifications, including those shown by Firebase. Call
  /// on sign-out, so the next user cannot read them.
  Future<void> clear() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {
      AppLogger.log('Could not clear notifications');
    }
  }

  void _tapped(NotificationResponse response) {
    final Object? data;
    try {
      data = jsonDecode(response.payload ?? '');
    } on FormatException {
      return;
    }
    if (data is Map<String, dynamic>) _onTap?.call(data);
  }
}
