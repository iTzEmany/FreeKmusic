import 'package:codecore/services/share/lan_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('10 000 distinct IPs keep the per-IP table under its cap; a blocked IP stays blocked', () {
    var now = DateTime(2026, 1, 1);
    final g = LanGuard(pin: '123456', maxTracked: 500, now: () => now);
    for (var i = 0; i < 5; i++) {
      g.check('9.9.9.9', 'x');
    }
    expect(g.isBlocked('9.9.9.9'), isTrue);
    for (var i = 0; i < 10000; i++) {
      g.check('10.${i ~/ 256 % 256}.${i % 256}.${i ~/ 65536}', 'bad');
      expect(g.trackedCount, lessThanOrEqualTo(500));
    }
    expect(g.isBlocked('9.9.9.9'), isTrue, reason: 'failure-only entries go first, a blocked IP stays within its window');
    expect(g.check('9.9.9.9', '123456'), isFalse);
  });

  test('entries are pruned once the window has passed', () {
    var now = DateTime(2026, 1, 1);
    final g = LanGuard(pin: '123456', maxTracked: 50, now: () => now);
    for (var i = 0; i < 40; i++) {
      g.check('1.1.1.$i', 'bad');
    }
    now = now.add(const Duration(seconds: 61));
    for (var i = 0; i < 20; i++) {
      g.check('2.2.2.$i', 'bad'); // past the cap: the stale ones are swept
    }
    expect(g.trackedCount, 20);
  });

  test('failures older than the window stop counting; the right PIN clears them', () {
    var now = DateTime(2026, 1, 1);
    final g = LanGuard(pin: '123456', now: () => now);
    for (var i = 0; i < 4; i++) {
      g.check('3.3.3.3', 'bad');
    }
    now = now.add(const Duration(seconds: 61));
    g.check('3.3.3.3', 'bad');
    expect(g.isBlocked('3.3.3.3'), isFalse);
    expect(g.check('3.3.3.3', '123456'), isTrue);
  });
}
