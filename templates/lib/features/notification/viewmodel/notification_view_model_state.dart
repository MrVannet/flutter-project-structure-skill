/// Push setup progress. The token itself is never part of the state, so state
/// logging cannot leak it.
enum NotificationViewModelState {
  /// Signed out, or not started.
  idle,

  /// Asking for permission or waiting for the token.
  registering,

  /// The user said no. Only the system settings can change this.
  denied,

  /// No token yet (for example APNs is not ready); a later token is still used.
  waitingForToken,

  /// This device has a token, but the backend has not stored it.
  tokenReady,

  /// The backend has stored the token: the user can receive pushes.
  registered,

  /// Something failed; `onSignedIn()` tries again.
  failure,
}
