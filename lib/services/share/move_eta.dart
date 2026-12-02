/// Time left of a copy from the speed of the last [window], not the average of the whole run (R-375):
/// a slow start or a pause on the Wi-Fi must not skew it for the rest of the move.
class MoveEta {
  MoveEta({
    this.window = const Duration(seconds: 20),
    Duration Function()? clock,
  }) : _clock = clock ?? _stopwatch();

  final Duration window;
  final Duration Function() _clock;
  final _samples = <({Duration at, int bytes})>[];

  static Duration Function() _stopwatch() {
    final sw = Stopwatch()..start();
    return () => sw.elapsed;
  }

  /// Bytes copied so far; call as progress arrives.
  void add(int bytes) {
    final now = _clock();
    _samples.add((at: now, bytes: bytes));
    while (_samples.length > 2 && now - _samples[1].at >= window) {
      _samples.removeAt(0);
    }
  }

  /// Seconds left for [total] bytes, or null while the speed is unknown (fewer than two samples or no progress).
  int? secondsLeft(int total) {
    if (_samples.length < 2) return null;
    final a = _samples.first, b = _samples.last;
    final secs = (b.at - a.at).inMilliseconds / 1000;
    final got = b.bytes - a.bytes;
    if (secs <= 0 || got <= 0) return null;
    return ((total - b.bytes).clamp(0, total) / (got / secs)).ceil();
  }
}
