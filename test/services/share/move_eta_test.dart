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
}
