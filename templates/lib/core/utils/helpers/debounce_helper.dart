import 'dart:async';

class DebounceHelper {
  final Duration delay;
  Timer? _timer;

  DebounceHelper({this.delay = const Duration(milliseconds: 500)});

  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void cancel() => _timer?.cancel();

  /// Call from the owner's `dispose()` / `close()`.
  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
