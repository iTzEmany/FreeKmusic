import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// What each ray of a «Corona» looks like: [level] 0..1 of its length, [tone]
/// 0 (the text colour) to 1 (the accent), [alpha]. A ray that is «off» is a
/// short neutral stub.
class RayLooks {
  RayLooks(this.rays) : level = Float32List(rays), tone = Float32List(rays), alpha = Float32List(rays);

  final int rays;
  final Float32List level, tone, alpha;

  /// Level of a silent ray, and the length of a stub.
  static const silence = 0.04;
  static const offAlpha = 0.38;

  /// Seconds from one look to the next, low bands first, [_spread] of them for the stagger.
  static const handover = 0.9;
  static const _spread = 0.36;

  // The loading wave: seconds per climb, its run past both ends, its width and height.
  static const _period = 1.6, _from = -0.35, _span = 1.7, _width = 0.15, _lift = 1 / 3;

  /// 0 = bottom (low bands), 1 = top.
  double _height(int k) => ((k + 0.5) / rays - 0.5).abs() * 2;

  /// The analysis: one level 0..1 per band.
  void lit(Float32List values) {
    for (var k = 0; k < rays; k++) {
      final v = values[SpectrumBarsPainter.bandOf(k, rays, values.length)];
      level[k] = v;
      tone[k] = 1;
      alpha[k] = 0.45 + 0.55 * v;
    }
  }

  /// Stubs; with [wave] (seconds since it started) a light climbing from the bottom.
  void off([double? wave]) {
    for (var k = 0; k < rays; k++) {
      var light = 0.0;
      if (wave != null) {
        final x = (_height(k) - ((wave / _period % 1) * _span + _from)) / _width;
        light = math.exp(-x * x);
      }
      level[k] = silence + light * _lift;
      tone[k] = math.min(1, light * 1.4);
      alpha[k] = offAlpha + (1 - offAlpha) * light;
    }
  }

  void copy(RayLooks o) {
    level.setAll(0, o.level);
    tone.setAll(0, o.tone);
    alpha.setAll(0, o.alpha);
  }

  /// [from] eased into [to], [seconds] into the handover.
  void blend(RayLooks from, RayLooks to, double seconds) {
    for (var k = 0; k < rays; k++) {
      final x = ((seconds - _height(k) * _spread) / (handover - _spread)).clamp(0.0, 1.0);
      final e = x * x * (3 - 2 * x); // soft at both ends, never more than 1.5x the mean speed
      level[k] = from.level[k] + (to.level[k] - from.level[k]) * e;
      tone[k] = from.tone[k] + (to.tone[k] - from.tone[k]) * e;
      alpha[k] = from.alpha[k] + (to.alpha[k] - from.alpha[k]) * e;
    }
  }

  bool sameAs(RayLooks o) {
    for (var k = 0; k < rays; k++) {
      if ((level[k] - o.level[k]).abs() > 0.005 || (tone[k] - o.tone[k]).abs() > 0.005 || (alpha[k] - o.alpha[k]).abs() > 0.005) {
        return false;
      }
    }
    return true;
  }
}

/// «Corona»: rays growing out of the cover (mockup `player-scelto.html` § 2 and § 4).
/// [looks] says how long and how lit each one is; [repaint] says it changed.
/// The canvas is the cover grown by [halo] on every side.
class SpectrumBarsPainter extends CustomPainter {
  SpectrumBarsPainter({required this.looks, required this.halo, required this.square, required this.color, required this.offColor, super.repaint});

  final RayLooks looks;
  final double halo;
  /// Desktop square cover: rays on the four sides instead of around the ring.
  final bool square;
  final Color color, offColor;

  static int raysFor({required bool square}) => square ? 48 : 60;

  int get rays => looks.rays;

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
      paint.color = Color.lerp(offColor, color, looks.tone[k])!.withValues(alpha: looks.alpha[k]);
      canvas.drawLine(from, from + dir * (3 + looks.level[k] * (halo - 14)), paint);
    }
  }

  @override
  bool shouldRepaint(SpectrumBarsPainter old) =>
      old.looks != looks || old.halo != halo || old.square != square || old.color != color || old.offColor != offColor;
}
