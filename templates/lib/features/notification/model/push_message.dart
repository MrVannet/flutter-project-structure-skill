/// A push that arrived while the app is open.
class PushMessage {
  final String title;
  final String body;

  /// Sent by the backend with the push; used when the user taps it.
  final Map<String, dynamic> data;

  const PushMessage({
    required this.title,
    required this.body,
    this.data = const {},
  });
}
