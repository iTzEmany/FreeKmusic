import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A thin round-capped arc with a detached dot trailing its moving end (D-541).
/// [progress] (1 → 0) is the part of the ring still drawn; it ends at the top and
/// the dot sits behind its start. [gapAngle] is the angle (radians) from the arc
/// start back to the dot centre; by default the dot is a clear 2 px off the cap.
class BrokenRingPainter extends CustomPainter {
  const BrokenRingPainter({
    required this.progress,
    required this.color,
    this.gapAngle,
    this.stroke = 2,
    this.dotRadius = 2.5,
  });

  final double progress;
  final Color color;
  final double? gapAngle;
  final double stroke, dotRadius;

  static const _gap = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = (size.width - 3) / 2;
    final start = -math.pi / 2 + 2 * math.pi * (1 - progress);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      start,
      2 * math.pi * progress,
      false,
      paint,
    );
    if (progress > 0) {
      final a = start - (gapAngle ?? (stroke / 2 + _gap + dotRadius) / r);
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r,
        dotRadius,
        paint..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(BrokenRingPainter o) =>
      o.progress != progress ||
      o.color != color ||
      o.gapAngle != gapAngle ||
      o.stroke != stroke ||
      o.dotRadius != dotRadius;
}
