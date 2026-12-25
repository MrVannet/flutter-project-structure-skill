/// Local application model, not a backend response schema.
final class TokenPair {
  final String accessToken;
  final String? refreshToken;

  const TokenPair({required this.accessToken, this.refreshToken});

  bool get isValid =>
      accessToken.trim().isNotEmpty &&
      (refreshToken == null || refreshToken!.trim().isNotEmpty);
}

/// A snapshot belongs to one login/logout generation. Identity changes
/// whenever credentials rotate, even if the server returns identical strings.
final class SessionSnapshot {
  final int generation;
  final TokenPair tokens;

  final Object revision = Object();

  SessionSnapshot(this.generation, this.tokens);
}
