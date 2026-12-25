import '../../storage/secure_storage_service.dart';
import '../../storage/session_model.dart';
import 'token_refresh_model.dart';

/// Single-flight refresh for the active main-isolate session.
class TokenRefreshService {
  TokenRefreshAdapter? adapter;

  SessionSnapshot? _flightFor;
  Future<SessionSnapshot?>? _flight;
  Object? _unavailableFor;
  final Stopwatch _cooldown = Stopwatch();

  // Brief local cooldown avoids a burst of late 401s after an outage.
  static const retryDelay = Duration(seconds: 2);

  Future<SessionSnapshot?> recover(
    SessionSnapshot rejected, {
    required void Function() onExpired,
  }) async {
    final current = await SecureStorageService.snapshot();
    if (current == null || current.generation != rejected.generation) {
      return null;
    }
    // Late 401 from a request sent before a successful rotation.
    if (!identical(current, rejected)) return current;
    if (identical(_flightFor, rejected) && _flight != null) {
      return _flight!;
    }

    if (identical(_unavailableFor, rejected.revision) &&
        _cooldown.elapsed < retryDelay) {
      return null;
    }
    final flight = _refresh(rejected, onExpired);
    _flightFor = rejected;
    _flight = flight;
    try {
      final result = await flight;
      if (result == null && SecureStorageService.isCurrent(rejected)) {
        _unavailableFor = rejected.revision;
        _cooldown
          ..reset()
          ..start();
      }
      return result;
    } finally {
      if (identical(_flight, flight)) {
        _flight = null;
        _flightFor = null;
      }
    }
  }

  Future<void> reject(
    SessionSnapshot rejected,
    void Function() onExpired,
  ) async {
    if (await SecureStorageService.clearIfCurrent(rejected)) onExpired();
  }

  Future<SessionSnapshot?> _refresh(
    SessionSnapshot rejected,
    void Function() onExpired,
  ) async {
    final refresh = rejected.tokens.refreshToken;
    final transport = adapter;
    if (refresh == null || transport == null) {
      // Original fallback for applications without a refresh contract.
      await reject(rejected, onExpired);
      return null;
    }
    TokenRefreshResult result;
    try {
      result = await transport(refresh);
    } catch (_) {
      // Transport exceptions are ambiguous; keep the existing session.
      return null;
    }
    if (!SecureStorageService.isCurrent(rejected)) return null;
    switch (result) {
      case TokenRefreshRejected():
        await reject(rejected, onExpired);
        return null;
      case TokenRefreshUnavailable():
        return null;
      case TokenRefreshed(:final tokens):
        if (!tokens.isValid || tokens.refreshToken == null) return null;
        return SecureStorageService.rotateIfCurrent(rejected, tokens);
    }
  }
}
