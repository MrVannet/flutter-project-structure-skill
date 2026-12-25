import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../configs/config_reader.dart';
import '../configs/environment.dart';

/// Background isolates do not navigate, access UI state or log payloads.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Add an approved, bounded data task here only if required.
}

class FcmService {
  final FirebaseMessaging _messaging;
  final String _flavor;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _started = false;
  void Function()? _onTapQueued;
  Map<String, dynamic>? _pendingTap;
  FcmService._(this._messaging, this._flavor);

  static Future<FcmService?> initialize() async {
    if (!ConfigReader.fcmEnabled) return null;
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      throw StateError('FCM native configuration required for this platform');
    }
    final expectedAppId = defaultTargetPlatform == TargetPlatform.android
        ? ConfigReader.firebaseAndroidAppId
        : ConfigReader.firebaseIosAppId;
    final expectedProject = ConfigReader.firebaseProjectId;
    if (expectedAppId.isEmpty || expectedProject.isEmpty) {
      throw StateError('FCM registration missing');
    }
    final app = Firebase.apps.isEmpty
        ? await Firebase.initializeApp()
        : Firebase.app();
    if (app.options.projectId != expectedProject ||
        app.options.appId != expectedAppId) {
      throw StateError('Firebase registration does not match active flavor');
    }
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    return FcmService._(
      FirebaseMessaging.instance,
      ConfigReader.env.nativeFlavor,
    );
  }

  /// Ask only at an appropriate point in the user experience. True when
  /// notifications are allowed.
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    final allowed =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
    if (allowed) await _messaging.setAutoInitEnabled(true);
    return allowed;
  }

  /// On Apple platforms allow APNs registration to finish first.
  Future<String?> getToken() async {
    final settings = await _messaging.getNotificationSettings();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      return null;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        await _messaging.getAPNSToken() == null) {
      return null;
    }
    // Kept on purpose: register() returns a Firebase Installation ID, not a
    // token, and needs a native opt-in that turns this API off. Migrate only
    // together with the backend.
    // ignore: deprecated_member_use
    return _messaging.getToken();
  }

  /// The app supplies callbacks from its real backend/payload contract.
  /// Default callbacks are inert; never display arbitrary payload content.
  Future<void> start({
    void Function(RemoteMessage)? onForeground,
    void Function()? onTapQueued,
    void Function(String)? onTokenRefresh,
    void Function()? onFailure,
  }) async {
    if (_started) return;
    _started = true;
    _onTapQueued = onTapQueued;
    void queue(RemoteMessage message) => queueTap(message.data);

    void failed(Object error, StackTrace stack) => onFailure?.call();
    try {
      _subscriptions.add(
        FirebaseMessaging.onMessage.listen(
          (message) => onForeground?.call(message),
          onError: failed,
        ),
      );
      _subscriptions.add(
        FirebaseMessaging.onMessageOpenedApp.listen(queue, onError: failed),
      );
      _subscriptions.add(
        // Paired with getToken(); see the note there.
        // ignore: deprecated_member_use
        _messaging.onTokenRefresh.listen(
          (token) => onTokenRefresh?.call(token),
          onError: failed,
        ),
      );
      final initial = await _messaging.getInitialMessage();
      if (_started && initial != null) queue(initial);
    } catch (_) {
      await dispose();
      onFailure?.call();
    }
  }

  /// Route only exact allowlisted destinations after startup and authorization.
  String? takePendingRoute({
    required bool ready,
    required bool authorized,
    required String? Function(Map<String, dynamic> data) decode,
    required Set<String> allowedRoutes,
  }) {
    if (!ready || !authorized || _pendingTap == null) return null;
    final data = _pendingTap!;
    _pendingTap = null;
    final path = decode(data);
    return path != null && allowedRoutes.contains(path) ? path : null;
  }

  /// Keeps the data of a tapped notification until the app is ready for it.
  /// Also used for notifications shown by `LocalNotificationService`.
  void queueTap(Map<String, dynamic> data) {
    _pendingTap = data;
    _onTapQueued?.call();
  }

  void clearPendingTap() => _pendingTap = null;
  String topicName(String topic) {
    if (!RegExp(r'^[a-zA-Z0-9_.~-]{1,100}$').hasMatch(topic)) {
      throw ArgumentError('Invalid topic name');
    }
    return '${_flavor}_$topic';
  }

  Future<void> subscribeToTopic(String topic) =>
      _messaging.subscribeToTopic(topicName(topic));
  Future<void> unsubscribeFromTopic(String topic) =>
      _messaging.unsubscribeFromTopic(topicName(topic));

  Future<void> dispose() async {
    _started = false;
    clearPendingTap();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }
}
