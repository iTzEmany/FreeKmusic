import 'dart:math';

/// When to try a failed operation again (198.1): one type for every retry of the app.
/// A table of waits (optionally spread by jitter), a linear or a fixed wait, or a wait the
/// server asked for. [nextDelay] is pure: tests inject the [Random] and pass the retry count.
class RetryPolicy {
  /// A table: retry number n waits `delays[n]`, then give up. Delays are spread by ± [jitter]
  /// (a fraction) so parallel retries do not collide.
  RetryPolicy({
    this.delays = const [Duration(seconds: 5), Duration(seconds: 20), Duration(seconds: 60)],
    this.jitter = 0.2,
    Random? random,
  }) : maxRetries = delays.length,
       maxWait = null,
       _at = null,
       _random = random ?? Random();

  /// Waits `base * n` before retry n; gives up when the failure count reaches [maxFailures]
  /// (the guest of a Jam: no jitter).
  factory RetryPolicy.linear(Duration base, int maxFailures) =>
      RetryPolicy(delays: [for (var n = 1; n < maxFailures; n++) base * n], jitter: 0);

  /// The same wait every time, without end (a failed request is never retried in a tight loop).
  RetryPolicy.fixed(Duration wait)
    : delays = const [],
      jitter = 0,
      maxRetries = null,
      maxWait = null,
      _at = ((_) => wait),
      _random = null;

  /// The wait comes from the server (`Retry-After`): at most [maxRetries] times, never longer
  /// than [maxWait]; without a hint [fallback] is used.
  RetryPolicy.hinted({int this.maxRetries = 2, Duration this.maxWait = const Duration(seconds: 10), Duration fallback = const Duration(seconds: 2)})
    : delays = const [],
      jitter = 0,
      _at = ((_) => fallback),
      _random = null;

  final List<Duration> delays;

  /// Delays are spread by ± this fraction.
  final double jitter;

  /// How many retries are allowed; null = no limit.
  final int? maxRetries;

  /// A wait longer than this is not waited for (null = any).
  final Duration? maxWait;

  final Duration Function(int)? _at;
  final Random? _random;

  /// Wait before retry number [retriesDone] + 1; null = give up. [retryable] false (a permanent
  /// error) gives up at once; [hint] is a wait the server asked for.
  Duration? nextDelay(int retriesDone, {bool retryable = true, Duration? hint}) {
    if (!retryable || (maxRetries != null && retriesDone >= maxRetries!)) return null;
    final at = _at;
    var d = hint ?? (at != null ? at(retriesDone) : delays[retriesDone]);
    if (maxWait != null && d > maxWait!) return null;
    if (jitter > 0 && hint == null && at == null) {
      final factor = 1 + (_random!.nextDouble() * 2 - 1) * jitter;
      d = Duration(milliseconds: (d.inMilliseconds * factor).round());
    }
    return d;
  }
}
