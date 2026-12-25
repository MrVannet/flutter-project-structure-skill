import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../model/push_message.dart';
import '../repository/notification_repository.dart';
import 'notification_view_model_state.dart';

/// Registers this device for pushes while a user is signed in. `main.dart`
/// connects it to `FcmService`, the session and logout.
class NotificationViewModelCubit extends Cubit<NotificationViewModelState> {
  NotificationViewModelCubit({
    required this._requestPermission,
    required this._getToken,
    required this._repository,
    this._retryDelay = const Duration(seconds: 2),
  }) : super(NotificationViewModelState.idle);

  final Future<bool> Function() _requestPermission;
  final Future<String?> Function() _getToken;
  final NotificationRepository _repository;

  /// Pause between token attempts: on iOS the token is null until APNs answers.
  final Duration _retryDelay;
  static const int _maxAttempts = 5;

  /// Identifies the current sign-in; null when signed out. Work started for an
  /// earlier session is dropped when it finishes.
  Object? _session;
  String? _token;

  /// The save in progress. Firebase reports a new token both from getToken and
  /// as a token change; only one request is sent for it.
  (Object session, String token)? _saving;

  final StreamController<PushMessage> _messages = StreamController.broadcast();

  /// Pushes to show while the app is open.
  Stream<PushMessage> get messages => _messages.stream;

  /// A push arrived while the app is open. Dropped when nobody is signed in or
  /// the user refused notifications, and when it has no text (data only).
  void onForegroundMessage({
    String? title,
    String? body,
    Map<String, dynamic> data = const {},
  }) {
    if (isClosed || _session == null) return;
    if (state == NotificationViewModelState.denied) return;
    final message = PushMessage(
      title: title?.trim() ?? '',
      body: body?.trim() ?? '',
      data: data,
    );
    if (message.title.isEmpty && message.body.isEmpty) return;
    _messages.add(message);
  }

  @override
  Future<void> close() async {
    unawaited(_messages.close());
    await super.close();
  }

  bool _isCurrent(Object session) => !isClosed && identical(session, _session);

  /// Asks for permission, then gets and saves the token.
  Future<void> onSignedIn() async {
    if (isClosed || state == NotificationViewModelState.registering) return;
    final session = _session = Object();
    emit(NotificationViewModelState.registering);
    try {
      final allowed = await _requestPermission();
      if (!_isCurrent(session)) return;
      if (!allowed) {
        emit(NotificationViewModelState.denied);
        return;
      }
      for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
        final token = await _getToken();
        if (!_isCurrent(session)) return;
        if (token != null) {
          await _save(token, session);
          return;
        }
        if (attempt < _maxAttempts) {
          await Future<void>.delayed(_retryDelay);
          // A token may have arrived through onTokenChanged meanwhile.
          if (!_isCurrent(session) || _token != null) return;
        }
      }
      emit(NotificationViewModelState.waitingForToken);
    } catch (_) {
      // Do not log: the error may contain the token.
      if (_isCurrent(session)) emit(NotificationViewModelState.failure);
    }
  }

  /// Firebase replaced the token. Ignored when signed out: the next sign-in
  /// reads the current one.
  Future<void> onTokenChanged(String token) async {
    final session = _session;
    if (session == null || isClosed) return;
    try {
      await _save(token, session);
    } catch (_) {
      if (_isCurrent(session)) emit(NotificationViewModelState.failure);
    }
  }

  Future<void> _save(String token, Object session) async {
    if (token == _token && state == NotificationViewModelState.registered) {
      return;
    }
    final request = (session, token);
    if (_saving == request) return;
    _token = token;
    _saving = request;
    final bool saved;
    try {
      saved = await _repository.saveToken(token);
    } finally {
      if (_saving == request) _saving = null;
    }
    // A newer token or session owns the state now.
    if (!_isCurrent(session) || token != _token) return;
    emit(
      saved
          ? NotificationViewModelState.registered
          : NotificationViewModelState.tokenReady,
    );
  }

  /// Call before the login tokens are cleared, while the backend still accepts
  /// the user's requests.
  Future<void> beforeLogout() async {
    final token = _token;
    _token = null;
    _session = null; // stop work in progress from saving the token again
    if (!isClosed) emit(NotificationViewModelState.idle);
    if (token != null) await _repository.removeToken(token);
  }

  /// The session ended. After an expired session the backend cannot be called,
  /// so it must drop the token itself.
  void onSignedOut() {
    _session = null;
    _token = null;
    if (!isClosed) emit(NotificationViewModelState.idle);
  }
}
