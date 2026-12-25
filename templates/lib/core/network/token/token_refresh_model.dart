import '../../storage/session_model.dart';

sealed class TokenRefreshResult {
  const TokenRefreshResult();
}

/// Return the complete usable pair. If the backend does not rotate refresh
/// tokens, explicitly return the previous refresh token, per its contract.
final class TokenRefreshed extends TokenRefreshResult {
  final TokenPair tokens;
  const TokenRefreshed(this.tokens);
}

/// Only for a documented, definitive invalid/revoked refresh credential.
final class TokenRefreshRejected extends TokenRefreshResult {
  const TokenRefreshRejected();
}

/// Network loss, timeout, server error, ambiguous response, etc.
final class TokenRefreshUnavailable extends TokenRefreshResult {
  const TokenRefreshUnavailable();
}

/// Implement using the documented backend and a separate, bounded HTTP client.
/// Never call AppService from here and never log tokens or raw responses.
typedef TokenRefreshAdapter = Future<TokenRefreshResult> Function(
  String refreshToken,
);
