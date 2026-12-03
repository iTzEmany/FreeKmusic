import 'package:codecore/services/share/move_eta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'time left follows the recent speed, not the average of the whole run',
    () {
      var t = Duration.zero;
      final eta = MoveEta(window: const Duration(seconds: 10), clock: () => t);
      eta.add(0);
      expect(eta.secondsLeft(1000), isNull, reason: 'one sample: no speed yet');
      t = const Duration(seconds: 100); // a slow start: 100 B in 100 s
      eta.add(100);
      t = const Duration(seconds: 105);
      eta.add(600);
      t = const Duration(seconds: 110); // then 100 B/s
      eta.add(1100);
      // the whole-run average is 10 B/s (100 s left); the last 10 s say 100 B/s
      expect(eta.secondsLeft(2100), 10);
    },
  );

  test('no progress gives no estimate', () {
    var t = Duration.zero;
    final eta = MoveEta(clock: () => t)..add(5);
    t = const Duration(seconds: 3);
    eta.add(5);
    expect(eta.secondsLeft(100), isNull);
  });

  test('a stall drops the estimate (the clock counts, not only the samples)', () {
    var t = Duration.zero;
    final eta = MoveEta(window: const Duration(seconds: 10), clock: () => t)
      ..add(0);
    t = const Duration(seconds: 1);
    eta.add(100);
    expect(eta.secondsLeft(1000), 9);
    t = const Duration(seconds: 5); // nothing arrived for 4 s: slower
    expect(eta.secondsLeft(1000), greaterThan(9));
    t = const Duration(seconds: 12);
    expect(eta.secondsLeft(1000), isNull);
  });

  test('an absurd estimate (over 99 h) is not shown', () {
    var t = Duration.zero;
    final eta = MoveEta(clock: () => t)..add(0);
    t = const Duration(seconds: 1);
    eta.add(1);
    expect(eta.secondsLeft(10 << 30), isNull);
  });
}
