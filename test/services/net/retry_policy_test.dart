import 'dart:math';

import 'package:codecore/services/net/retry_policy.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fixed implements Random {
  _Fixed(this.value);
  final double value;
  @override
  bool nextBool() => value > .5;
  @override
  double nextDouble() => value;
  @override
  int nextInt(int max) => (value * max).floor();
}

void main() {
  group('table (offline_runner / download_queue profile)', () {
    test('3 attempts at 5, 20 and 60 s, then give up', () {
      final p = RetryPolicy(random: _Fixed(.5));
      expect(p.nextDelay(0), const Duration(seconds: 5));
      expect(p.nextDelay(1), const Duration(seconds: 20));
      expect(p.nextDelay(2), const Duration(seconds: 60));
      expect(p.nextDelay(3), isNull);
      expect(p.maxRetries, 3);
    });

    test('jitter spreads the delay by ±20 % (bounds)', () {
      expect(RetryPolicy(random: _Fixed(0)).nextDelay(1), const Duration(seconds: 16));
      expect(RetryPolicy(random: _Fixed(1)).nextDelay(1), const Duration(seconds: 24));
    });

    test('a server hint is never jittered', () {
      expect(RetryPolicy(random: _Fixed(1)).nextDelay(1, hint: const Duration(seconds: 10)), const Duration(seconds: 10));
    });

    test('a non-retryable error gives up at once', () {
      expect(RetryPolicy().nextDelay(0, retryable: false), isNull);
    });
  });

  test('table without jitter (playlist_import profile) returns the exact entries', () {
    final p = RetryPolicy(delays: const [Duration(seconds: 30), Duration(minutes: 1), Duration(minutes: 2)], jitter: 0);
    expect([for (var i = 0; i < 3; i++) p.nextDelay(i)], [const Duration(seconds: 30), const Duration(minutes: 1), const Duration(minutes: 2)]);
    expect(p.nextDelay(3), isNull);
  });

  test('linear (jam_guest profile): base * failures, gives up at maxFailures', () {
    final p = RetryPolicy.linear(const Duration(seconds: 1), 6);
    // failures counted after the increment: wait = backoff * failures, give up when failures >= 6
    expect([for (var f = 1; f < 6; f++) p.nextDelay(f - 1)], [for (var f = 1; f < 6; f++) Duration(seconds: f)]);
    expect(p.nextDelay(5), isNull);
    expect(RetryPolicy.linear(const Duration(seconds: 1), 0).nextDelay(0), isNull);
    expect(RetryPolicy.linear(const Duration(seconds: 1), 1).nextDelay(0), isNull);
  });

  test('fixed (similar_queue profile): the same wait forever', () {
    final p = RetryPolicy.fixed(const Duration(minutes: 1));
    expect(p.nextDelay(0), const Duration(minutes: 1));
    expect(p.nextDelay(1000), const Duration(minutes: 1));
  });

  group('hinted (http_client 429 profile)', () {
    final p = RetryPolicy.hinted();
    test('waits what the server asked, twice at most', () {
      expect(p.nextDelay(0, hint: const Duration(seconds: 3)), const Duration(seconds: 3));
      expect(p.nextDelay(1, hint: const Duration(seconds: 10)), const Duration(seconds: 10));
      expect(p.nextDelay(2, hint: const Duration(seconds: 1)), isNull);
    });
    test('a wait over 10 s is not waited for; no hint = 2 s', () {
      expect(p.nextDelay(0, hint: const Duration(seconds: 11)), isNull);
      expect(p.nextDelay(0), const Duration(seconds: 2));
    });
  });
}
