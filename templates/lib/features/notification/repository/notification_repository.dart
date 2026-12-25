/// Links this device's push token to the signed-in user on the backend.
///
/// PLACEHOLDER: the backend API is not known yet, so nothing is sent and both
/// methods report false. When it is documented, add the paths to `ApiEndPoint`
/// and send the requests with `AppService` (authenticated), returning true on
/// `Success`. Never log the token.
class NotificationRepository {
  /// True once the backend has stored [token].
  Future<bool> saveToken(String token) async => false;

  /// True once the backend has removed [token]. Runs while the user is still
  /// signed in, so the request can be authenticated.
  Future<bool> removeToken(String token) async => false;
}
