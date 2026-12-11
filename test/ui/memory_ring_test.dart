import 'dart:math' as math;

import 'package:codecore/ui/screens/memory/memory_ring.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a tiny music share raised to its minimum never pushes «other» past the track', () {
    const dotR = 9.0, r = 60.0;
    final (music, other) = gaugeSweeps(0.005, 0.99, dotR, r);
    expect(music, greaterThanOrEqualTo(3 * dotR / r));
    expect(music + other, lessThanOrEqualTo(2 * math.pi - 40 * math.pi / 180));
    expect(other, greaterThan(0));
  });
}
