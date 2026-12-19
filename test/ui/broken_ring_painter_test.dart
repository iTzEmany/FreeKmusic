import 'dart:math' as math;

import 'package:codecore/ui/widgets/broken_ring_painter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _Rec implements Canvas {
  final arcs = <(double, double)>[];
  final dots = <(Offset, double)>[];
  final turns = <double>[];

  @override
  void rotate(double radians) => turns.add(radians);

  @override
  void drawArc(Rect r, double s, double sw, bool c, Paint p) => arcs.add((s, sw));

  @override
  void drawCircle(Offset c, double radius, Paint p) => dots.add((c, radius));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  const size = Size(18, 18);

  test('half ring ends at the top with a detached dot behind its start', () {
    final rec = _Rec();
    const BrokenRingPainter(progress: 0.5, color: Colors.red).paint(rec, size);
    expect(rec.arcs.single.$1, closeTo(math.pi / 2, 1e-9));
    expect(rec.arcs.single.$2, closeTo(math.pi, 1e-9));
    expect(rec.dots.single.$2, 2.5);
    // Dot centre sits on the ring, 5.5 px of arc before the start (cap 1 + gap 2 + dot 2.5).
    final r = (size.width - 3) / 2;
    final a = math.pi / 2 - 5.5 / r;
    final c = size.center(Offset.zero) + Offset(math.cos(a), math.sin(a)) * r;
    expect((rec.dots.single.$1 - c).distance, lessThan(1e-9));
  });

  test('custom gapAngle moves the dot; empty ring has no dot', () {
    final rec = _Rec();
    const BrokenRingPainter(progress: 1, color: Colors.red, gapAngle: 0.5).paint(rec, size);
    final r = (size.width - 3) / 2;
    final a = -math.pi / 2 - 0.5;
    final c = size.center(Offset.zero) + Offset(math.cos(a), math.sin(a)) * r;
    expect((rec.dots.single.$1 - c).distance, lessThan(1e-9));
    final empty = _Rec();
    const BrokenRingPainter(progress: 0, color: Colors.red).paint(empty, size);
    expect(empty.dots, isEmpty);
  });

  test('track mode: full track, arc on top, dot also at progress 0', () {
    final r = (size.width - 3) / 2;
    final gh = 5.5 / r;
    for (final prog in [0.0, 0.5]) {
      final rec = _Rec();
      BrokenRingPainter(progress: prog, color: Colors.red, track: Colors.blue, rotation: 1)
          .paint(rec, size);
      expect(rec.arcs.first.$1, closeTo(-math.pi / 2 + gh, 1e-9));
      expect(rec.arcs.first.$2, closeTo(2 * math.pi - 2 * gh, 1e-9));
      expect(rec.arcs.length, prog > 0 ? 2 : 1);
      if (prog > 0) expect(rec.arcs.last.$2, closeTo((2 * math.pi - 2 * gh) * prog, 1e-9));
      expect(rec.dots.single.$2, 2.5);
      expect(rec.turns, [1]);
    }
  });

  test('shouldRepaint on any parameter', () {
    const a = BrokenRingPainter(progress: 1, color: Colors.red);
    expect(a.shouldRepaint(const BrokenRingPainter(progress: 1, color: Colors.red)), isFalse);
    expect(a.shouldRepaint(const BrokenRingPainter(progress: 0.5, color: Colors.red)), isTrue);
    expect(a.shouldRepaint(const BrokenRingPainter(progress: 1, color: Colors.blue)), isTrue);
    expect(a.shouldRepaint(const BrokenRingPainter(progress: 1, color: Colors.red, gapAngle: 1)), isTrue);
    expect(a.shouldRepaint(const BrokenRingPainter(progress: 1, color: Colors.red, track: Colors.blue)), isTrue);
    expect(a.shouldRepaint(const BrokenRingPainter(progress: 1, color: Colors.red, rotation: 1)), isTrue);
  });
}
