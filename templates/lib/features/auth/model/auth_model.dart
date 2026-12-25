/// Login request body.
class LoginRequest {
  final String username;
  final String password;

  const LoginRequest({required this.username, required this.password});

  Map<String, dynamic> toJson() => {'username': username, 'password': password};
}

/// Login response. Adjust the keys to the real API.
class AuthModel {
  final String accessToken;
  final String? refreshToken;

  const AuthModel({required this.accessToken, this.refreshToken});

  /// Missing or non-string tokens become empty / null instead of throwing;
  /// check [isValid] before using the result.
  factory AuthModel.fromJson(Map<String, dynamic> json) {
    final access = json['accessToken'] ?? json['access_token'];
    final refresh = json['refreshToken'] ?? json['refresh_token'];
    return AuthModel(
      accessToken: access is String ? access : '',
      refreshToken: refresh is String && refresh.isNotEmpty ? refresh : null,
    );
  }

  bool get isValid => accessToken.isNotEmpty;
}
