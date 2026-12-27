import 'dart:async';

/// Coalesces rapid calls (such as search input) into a single delayed action.
final class Debouncer {
  Debouncer({this.duration = const Duration(milliseconds: 280)});

  final Duration duration;
  Timer? _timer;

  bool get isActive => _timer?.isActive ?? false;

  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(duration, action);
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    cancel();
  }
}

/// Tracks a monotonic sequence number so out-of-order async responses are
/// ignored once a newer request starts.
final class LatestRequestToken {
  int _sequence = 0;

  int next() {
    _sequence += 1;
    return _sequence;
  }

  bool isCurrent(int token) => token == _sequence;

  void invalidate() {
    _sequence += 1;
  }
}
