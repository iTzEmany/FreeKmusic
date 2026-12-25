/// Keeps the secondary text readable (≥ 4.5:1) over coloured backgrounds: the
/// hue stays, only the lightness moves (mockup `sfondi.html` §3).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart';

import 'cc_colors.dart';
import 'palette.dart';
import 'theme_background_model.dart';

/// The contrast the colours are limited for: a little over 4.5 for rounding.
const _target = 4.6;

/// The secondary text over colours: half way to [text], and further if even the
/// plain [bg] needs it.
Color strongMuted(Color muted, Color text, Color bg) =>
    ensureContrast(Color.lerp(muted, text, 0.5)!, bg, min: _target);

/// The luminance of the weaker of the two texts, and whether they are light.
({double m, bool light}) _weakest(Color muted, Color text, Color bg) {
  final a = muted.computeLuminance(), b = text.computeLuminance();
  final light = a > bg.computeLuminance();
  return (m: light ? math.min(a, b) : math.max(a, b), light: light);
}

/// Light text wants a luminance ceiling behind it, dark text a floor.
({bool ceiling, double y}) _limit(Color muted, Color text, Color bg) {
  final (:m, light: ceiling) = _weakest(muted, text, bg);
  final y = ceiling ? (m + 0.05) / _target - 0.05 : _target * (m + 0.05) - 0.05;
  return (ceiling: ceiling, y: y.clamp(0.0, 1.0));
}

/// The only colours a painter may use (only blended with each other and with
/// `c.bg`, source-over): those of [b] (of [cover] for that kind) brought within
/// the legibility limit and then towards `c.bg` by the intensity. [c] is the
/// resolved theme. Empty when [b] is not a colour kind: paint it solid.
List<Color> safeBackgroundColors(ThemeBackground b, CcColors c, {List<Color> cover = const []}) {
  if (!b.isColored) return const [];
  final source = b.kind == ThemeBackgroundKind.cover ? cover.take(4) : b.colors;
  var (:ceiling, :y) = _limit(c.textMuted, c.text, c.bg);
  while (true) {
    final out = [for (final x in source) Color.lerp(c.bg, _within(x, y, ceiling), b.intensity)!];
    if (ceiling || y >= 1) return out;
    // Under a floor a blend can be darker than both its ends: raise the floor
    // until the darkest blend reads too.
    final m = _weakest(c.textMuted, c.text, c.bg).m;
    final short = 4.55 * (m + 0.05) - 0.05 - darkestBlend([...out, c.bg]);
    if (short <= 0) return out;
    y = math.min(1, y + math.max(short, 0.01));
  }
}

/// A grey as hard to read on as the hardest colour a painter can reach.
Color worstColored(Color muted, Color text, Color bg) {
  var (:ceiling, :y) = _limit(muted, text, bg);
  // Over a floor the colours stop at the check of [safeBackgroundColors].
  if (!ceiling) y = (4.55 * (_weakest(muted, text, bg).m + 0.05) - 0.05).clamp(0.0, 1.0);
  final v = _unlin(y) * 255;
  final x = (ceiling ? v.ceil() : v.floor()).clamp(0, 255);
  return Color.fromARGB(255, x, x, x);
}

/// A lower bound (tight) of the luminance of any sRGB blend of [colors].
/// Luminance is convex, so each tangent plane bounds it from below (Frank-Wolfe).
double darkestBlend(List<Color> colors) {
  final v = [for (final c in colors) [c.r, c.g, c.b]];
  const w = [0.2126, 0.7152, 0.0722];
  var x = v.first;
  var best = 0.0;
  for (var k = 0; k < 200; k++) {
    var y = 0.0;
    final grad = List.filled(3, 0.0);
    for (var i = 0; i < 3; i++) {
      y += w[i] * _lin(x[i]);
      grad[i] = w[i] * (x[i] <= 0.04045 ? 1 / 12.92 : 2.4 / 1.055 * math.pow((x[i] + 0.055) / 1.055, 1.4));
    }
    double dot(List<double> p) => grad[0] * p[0] + grad[1] * p[1] + grad[2] * p[2];
    final s = v.reduce((a, b) => dot(a) <= dot(b) ? a : b);
    best = math.max(best, y + dot(s) - dot(x));
    x = [for (var i = 0; i < 3; i++) x[i] + (s[i] - x[i]) * 2 / (k + 2)];
  }
  return best;
}

double _lin(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
double _unlin(double v) => v <= 0.0031308 ? 12.92 * v : 1.055 * math.pow(v, 1 / 2.4) - 0.055;

/// [color] as it is when within the limit [y], else moved onto it in OKLCH
/// lightness (bisection).
Color _within(Color color, double y, bool ceiling) {
  bool ok(Color x) => ceiling ? x.computeLuminance() <= y : x.computeLuminance() >= y;
  if (ok(color)) return color;
  double cbrt(double v) => math.pow(v, 1 / 3).toDouble();
  final r = _lin(color.r), g = _lin(color.g), bl = _lin(color.b);
  final l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * bl);
  final m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * bl);
  final s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * bl);
  final okL = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s;
  final a = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
  final b = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
  var lo = ceiling ? 0.0 : okL, hi = ceiling ? okL : 1.0;
  var out = ceiling ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
  for (var i = 0; i < 22; i++) {
    final mid = (lo + hi) / 2;
    final x = _fromOklab(mid, a, b);
    final passes = ok(x);
    if (passes) out = x;
    // The passing side is below under a ceiling, above over a floor.
    passes == ceiling ? lo = mid : hi = mid;
  }
  return out;
}

/// OKLab to an 8-bit sRGB colour, losing chroma until it is inside the gamut.
Color _fromOklab(double okL, double a, double b) {
  double cube(double v) => v * v * v;
  for (var i = 0; ; i++) {
    final l = cube(okL + 0.3963377774 * a + 0.2158037573 * b);
    final m = cube(okL - 0.1055613458 * a - 0.0638541728 * b);
    final s = cube(okL - 0.0894841775 * a - 1.291485548 * b);
    final rgb = [
      4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s,
    ];
    if (i == 39 || rgb.every((v) => v >= -0.0005 && v <= 1.0005)) {
      final [r, g, bl] = [for (final v in rgb) (_unlin(v.clamp(0.0, 1.0)) * 255).round()];
      return Color.fromARGB(255, r, g, bl);
    }
    a *= 0.95;
    b *= 0.95;
  }
}

/// The range every channel of a picture under the text is held in («Copertina
/// sfocata»): inside it the luminance is within the limit by construction.
({int min, int max}) channelLimits(CcColors c) {
  final (:ceiling, :y) = _limit(c.textMuted, c.text, c.bg);
  final v = _unlin(y) * 255;
  return ceiling ? (min: 0, max: v.floor()) : (min: v.ceil().clamp(0, 255), max: 255);
}

/// RGBA pixels with every colour channel held in [min]..[max], alpha kept:
/// cut there, or with [squeeze] the whole range mapped into it (keeps the
/// detail of a blurred cover). A top-level function of one argument, to run
/// with `compute`.
Uint8List clampChannels(({Uint8List rgba, int min, int max, bool squeeze}) job) {
  final out = Uint8List.fromList(job.rgba);
  for (var i = 0; i < out.length; i++) {
    if (i % 4 == 3) continue;
    out[i] = job.squeeze ? job.min + out[i] * (job.max - job.min) ~/ 255 : out[i].clamp(job.min, job.max);
  }
  return out;
}

/// The point of a picture [muted] reads worst on, shown over the page colour
/// [bg] with [dim] of black over both: the lightest under light text, the
/// darkest under dark text.
Color? worstPixel(Uint8List rgba, double dim, Color muted, Color bg) {
  final lightText = muted.computeLuminance() > 0.18;
  final page = [bg.r * 255, bg.g * 255, bg.b * 255];
  Color? worst;
  var worstY = 0.0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    final a = rgba[i + 3] / 255;
    int shown(int k) => ((rgba[i + k] * a + page[k] * (1 - a)) * (1 - dim)).round();
    final c = Color.fromARGB(255, shown(0), shown(1), shown(2));
    final y = c.computeLuminance();
    if (worst == null || (lightText ? y > worstY : y < worstY)) {
      worst = c;
      worstY = y;
    }
  }
  return worst;
}
