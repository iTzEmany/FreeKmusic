import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// «Corona»: rays growing out of the cover (mockup `player-scelto.html` § 2 and § 4).
/// [values] holds one level 0..1 per band, band 0 = lowest; [repaint] says they changed.
/// The canvas is the cover grown by [halo] on every side.
class SpectrumBarsPainter extends CustomPainter {
  SpectrumBarsPainter({required this.values, required this.halo, required this.square, required this.color, super.repaint});

  final Float32List values;
  final double halo;
  /// Desktop square cover: rays on the four sides instead of around the ring.
  final bool square;
  final Color color;

  int get rays => square ? 48 : 60;

  /// The band ray [ray] of [rays] reads: low at the bottom, high at the top, same left and right.
  static int bandOf(int ray, int rays, int bands) =>
      math.min(bands - 1, (((ray + 0.5) / rays - 0.5).abs() * 2 * (bands - 1)).round());

  @override
  void paint(Canvas canvas, Size size) {
    final cover = Rect.fromLTWH(halo, halo, size.width - 2 * halo, size.height - 2 * halo);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = square ? 5 : 3.4;
    for (var k = 0; k < rays; k++) {
      final v = values[bandOf(k, rays, values.length)];
      final Offset from, dir;
      if (square) {
        // 12 per side, clockwise from the top left, 12 dp off the edge.
        final p = (k + 0.5) / rays * 4;
        final side = p.floor(), u = p - side;
        final (Offset at, Offset out) = switch (side) {
          0 => (Offset(cover.left + u * cover.width, cover.top), const Offset(0, -1)),
          1 => (Offset(cover.right, cover.top + u * cover.height), const Offset(1, 0)),
          2 => (Offset(cover.right - u * cover.width, cover.bottom), const Offset(0, 1)),
          _ => (Offset(cover.left, cover.bottom - u * cover.height), const Offset(-1, 0)),
        };
        from = at + out * 12;
        dir = out;
      } else {
        final a = (k + 0.5) / rays * 2 * math.pi;
        dir = Offset(math.sin(a), -math.cos(a));
        from = cover.center + dir * (cover.width / 2 - 1 + 8);
      }
      paint.color = color.withValues(alpha: 0.45 + 0.55 * v);
      canvas.drawLine(from, from + dir * (3 + v * (halo - 14)), paint);
    }
  }

  @override
  bool shouldRepaint(SpectrumBarsPainter old) =>
      old.values != values || old.halo != halo || old.square != square || old.color != color;
}
