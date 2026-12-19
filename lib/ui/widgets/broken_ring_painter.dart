import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A thin round-capped arc with a detached dot trailing its moving end (D-541).
/// [progress] (1 → 0) is the part of the ring still drawn; it ends at the top and
/// the dot sits behind its start. [gapAngle] is the angle (radians) from the arc
/// start back to the dot centre; by default the dot is a clear 2 px off the cap.
///
/// With [track] it is the wheel ring instead: the whole ring in [track] with a small
/// gap at the top, [progress] (0 → 1) filling it clockwise from the gap, and the dot
/// sitting in the gap (drawn at 0 too); [rotation] (radians) turns it about the centre.
class BrokenRingPainter extends CustomPainter {
  const BrokenRingPainter({
    required this.progress,
    required this.color,
    this.gapAngle,
    this.stroke = 2,
    this.dotRadius = 2.5,
    this.track,
    this.rotation = 0,
  });

  final double progress;
  final Color color;
  final double? gapAngle;
  final double stroke, dotRadius;
  final Color? track;
  final double rotation;

  static const _gap = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = (size.width - 3) / 2;
    if (track != null) return _paintTrack(canvas, c, r);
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

  void _paintTrack(Canvas canvas, Offset c, double r) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    // Half the gap: the dot, the gap on both sides and the round caps.
    final gh = (dotRadius * 2 + _gap * 2 + stroke) / r / 2;
    final full = 2 * math.pi - 2 * gh, s = -math.pi / 2 + gh;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(rotation)
      ..translate(-c.dx, -c.dy);
    canvas.drawArc(rect, s, full, false, paint..color = track!);
    paint.color = color;
    if (progress > 0) canvas.drawArc(rect, s, full * progress, false, paint);
    canvas
      ..drawCircle(c + Offset(0, -r), dotRadius, paint..style = PaintingStyle.fill)
      ..restore();
  }

  @override
  bool shouldRepaint(BrokenRingPainter o) =>
      o.progress != progress ||
      o.color != color ||
      o.gapAngle != gapAngle ||
      o.stroke != stroke ||
      o.dotRadius != dotRadius ||
      o.track != track ||
      o.rotation != rotation;
}
