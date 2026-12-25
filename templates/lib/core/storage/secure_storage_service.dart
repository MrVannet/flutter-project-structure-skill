import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../utils/helpers/app_logger.dart';
import 'session_model.dart';
import 'shared_preference_service.dart';

/// One credential record in platform secure storage. Mutations are serialized
/// within the main isolate; never write credentials from background isolates.
class SecureStorageService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );
  static const _keySession = 'auth_session_v1';
  static const _keyAccessToken = 'access_token';
  static const _keyRefreshToken = 'refresh_token';

  static final ValueNotifier<bool> _signedIn = ValueNotifier(false);
  static ValueListenable<bool> get signedIn => _signedIn;

  static SessionSnapshot? _current;
  static int _generation = 0;
  static bool _loaded = false;
  static Future<void>? _tail;

  /// Runs operations one at a time. The chain is dropped when idle, so a new
  /// operation never waits on a future owned by another zone (for example a
  /// finished widget test's fake-async zone, which would never complete it).
  static Future<T> _serial<T>(Future<T> Function() operation) {
    final previous = _tail;
    final result = previous == null
        ? operation()
        : previous.then((_) => operation());
    late final Future<void> tail;
    void done() {
      if (identical(_tail, tail)) _tail = null;
    }
    tail = result.then<void>(
      (_) => done(),
      onError: (Object _, StackTrace _) => done(),
    );
    _tail = tail;
    return result;
  }

  static bool isCurrent(SessionSnapshot snapshot) =>
      snapshot.generation == _generation && identical(snapshot, _current);

  static bool isSameSession(SessionSnapshot snapshot) =>
      snapshot.generation == _generation && _current != null;

  static Future<void> init() async {
    if (SharedPreferenceService.isFirstLaunch()) {
      await clearTokens();
      await SharedPreferenceService.setFirstLaunchDone();
    }
    final generation = ++_generation;
    await _serial(() async {
      if (generation != _generation) return;
      _loaded = false;
      _current = null;
      await _load();
    });
  }

  static Future<void> _load() async {
    if (_loaded) return;
    final generation = _generation;
    try {
      final stored = await _storage.read(key: _keySession);
      TokenPair? pair;
      if (stored != null) {
        final decoded = jsonDecode(stored) as Map<String, dynamic>;
        pair = TokenPair(
          accessToken: decoded['access'] as String,
          refreshToken: decoded['refresh'] as String?,
        );
      } else {
        // Read and migrate the v1.3 legacy keys only if no new record exists.
        final access = await _storage.read(key: _keyAccessToken);
        final refresh = await _storage.read(key: _keyRefreshToken);
        if (access != null && access.trim().isNotEmpty) {
          pair = TokenPair(
            accessToken: access,
            refreshToken: refresh == null || refresh.trim().isEmpty
                ? null
                : refresh,
          );
          await _persist(pair);
        }
      }
      if (pair != null && !pair.isValid) {
        throw const FormatException('Invalid stored session');
      }
      if (generation != _generation) return;
      _loaded = true;
      _current = pair == null ? null : SessionSnapshot(generation, pair);
      _signedIn.value = _current != null;
    } catch (_) {
      // Corrupt/undecryptable records must not become active credentials.
      await _wipe();
      if (generation == _generation) _invalidate();
    }
  }

  static Future<SessionSnapshot?> snapshot() => _serial(() async {
    await _load();
    final current = _current;
    return current != null && isCurrent(current) ? current : null;
  });

  static Future<String?> getAccessToken() async =>
      (await snapshot())?.tokens.accessToken;
  static Future<String?> getRefreshToken() async =>
      (await snapshot())?.tokens.refreshToken;
  static Future<bool> hasAccessToken() async => await getAccessToken() != null;

  /// New login. Supply both credentials together; never update one key alone.
  static Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) {
    final pair = TokenPair(accessToken: accessToken, refreshToken: refreshToken);
    if (!pair.isValid) {
      return Future<void>.error(ArgumentError('Invalid credential pair'));
    }
    final generation = ++_generation; // invalidate all previous requests now
    return _serial(() async {
      if (generation != _generation) {
        throw PlatformException(code: 'session_changed');
      }
      try {
        await _persist(pair);
      } catch (_) {
        await _wipe();
        if (generation == _generation) _invalidate();
        rethrow;
      }
      if (generation != _generation) {
        throw PlatformException(code: 'session_changed');
      }
      _loaded = true;
      _current = SessionSnapshot(generation, pair);
      _signedIn.value = true;
    });
  }

  /// Refresh commit is conditional on the precise snapshot still being active.
  static Future<SessionSnapshot?> rotateIfCurrent(
    SessionSnapshot expected,
    TokenPair pair,
  ) => _serial(() async {
    if (!isCurrent(expected)) return null;
    if (!pair.isValid) throw ArgumentError('Invalid credential pair');
    try {
      await _persist(pair);
    } catch (_) {
      await _wipe();
      if (isCurrent(expected)) _invalidate();
      rethrow;
    }
    if (!isCurrent(expected)) return null;
    final next = SessionSnapshot(expected.generation, pair);
    _current = next;
    return next;
  });

  static Future<bool> clearIfCurrent(SessionSnapshot expected) =>
      _serial(() async {
        if (!isCurrent(expected)) return false;
        final generation = _invalidate();
        await _wipe();
        return _generation == generation;
      });

  /// Logout invalidates in-flight requests immediately, before storage I/O.
  static Future<void> clearTokens() {
    _invalidate();
    return _serial(_wipe);
  }

  static int _invalidate() {
    _generation++;
    _current = null;
    _loaded = true;
    _signedIn.value = false;
    return _generation;
  }

  static Future<void> _persist(TokenPair pair) async {
    await _storage.write(
      key: _keySession,
      value: jsonEncode({
        'access': pair.accessToken,
        'refresh': pair.refreshToken,
      }),
    );
    await _storage.delete(key: _keyAccessToken);
    await _storage.delete(key: _keyRefreshToken);
  }

  static Future<void> _wipe() async {
    try {
      // Legacy keys first so an interrupted deletion cannot restore them.
      await _storage.delete(key: _keyAccessToken);
      await _storage.delete(key: _keyRefreshToken);
      await _storage.delete(key: _keySession);
    } on PlatformException {
      // Keep the previous unusable-storage recovery path.
      try {
        await _storage.deleteAll();
      } on PlatformException {
        // In-memory sign-out is still enforced. Persistent deletion is not
        // guaranteed on a broken platform store; report and repair on device.
        AppLogger.log('Secure credential deletion failed');
      }
    }
  }
}
