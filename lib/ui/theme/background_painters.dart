/// The eight coloured backgrounds, drawn once into small pictures (geometry of
/// the mockup `docs/storico/refactor/giro-natale/mockup/sfondi.html`, `PAINT`).
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/painting.dart';

import '../../core/app_log.dart';
import '../../core/theme/background_contrast.dart';
import '../../core/theme/theme_background_model.dart';

/// The second picture of an animated background is the same scene this later.
const kBackgroundSecondTime = 11.0;

/// An animated background is drawn larger than the page, so the drift never
/// shows an edge.
const kBackgroundMargin = 1.18;

/// A blurred cover: more margin (the blur fades at the edges), very few pixels.
const kCoverMargin = 1.24;
const kCoverScale = 0.25;
const kCoverBlur = 34.0;

/// Pictures of soft shapes are enlarged without a visible difference.
const _softPixels = 100000.0;

/// Filled waves have edges: one pixel per point on a phone.
const _layerPixels = 420000.0;

/// Thin lines blur when enlarged: the screen's own pixels, about 10 MB each.
const _linePixels = 2600000.0;

/// The pixel size of the pictures for a page of [painted] logical points (the
/// margin included, [margin]) on a screen of [dpr] pixels per point.
(int, int) backgroundPixels(ThemeBackgroundKind kind, int variant, Size painted, double dpr, double margin) {
  final area = math.max(1.0, painted.width * painted.height);
  double fit(double max, double pixels) => math.min(max, math.sqrt(pixels / area));
  final scale = switch ((kind, variant)) {
    (ThemeBackgroundKind.waves, 1) => fit(dpr / margin, _linePixels),
    (ThemeBackgroundKind.waves, _) => fit(1, _layerPixels),
    _ => fit(0.5, _softPixels),
  };
  return (math.max(1, (painted.width * scale).round()), math.max(1, (painted.height * scale).round()));
}

/// The background at time [t] as a picture of [pixels], laid out on a page of
/// [size] points. [colors] are `safeBackgroundColors`, [base] is the theme's
/// `bg`; `cover` paints like `mesh`. Blobs B is see-through around the shapes.
ui.Image renderBackground({
  required ThemeBackgroundKind kind,
  required int variant,
  required List<Color> colors,
  required Color base,
  required Size size,
  required (int, int) pixels,
  double t = 0,
}) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(pixels.$1 / size.width, pixels.$2 / size.height);
  switch (kind) {
    case ThemeBackgroundKind.blobs:
      variant == 0 ? _clouds(canvas, size, colors, base, t) : _drops(canvas, size, colors, base, t);
    case ThemeBackgroundKind.waves:
      variant == 0 ? _layers(canvas, size, colors, base, t) : _contours(canvas, size, colors, base, t);
    default:
      variant == 0 ? _soft(canvas, size, colors, base, t) : _bands(canvas, size, colors, t);
  }
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(pixels.$1, pixels.$2);
  } finally {
    picture.dispose();
  }
}

void _fill(Canvas c, Size s, Color color) => c.drawRect(Offset.zero & s, Paint()..color = color);

void _glow(Canvas c, Offset at, double r, Color color, double alpha) => c.drawRect(
  Rect.fromCircle(center: at, radius: r),
  Paint()
    ..shader = ui.Gradient.radial(
      at,
      r,
      [color.withValues(alpha: alpha), color.withValues(alpha: alpha / 2), color.withValues(alpha: 0)],
      const [0, 0.55, 1],
    ),
);

/// Mesh A «Morbido».
void _soft(Canvas c, Size s, List<Color> cols, Color base, double t) {
  const anchors = [(0.12, 0.08), (0.92, 0.28), (0.18, 0.72), (0.88, 0.94)];
  _fill(c, s, base);
  for (var i = 0; i < cols.length; i++) {
    final (x, y) = anchors[i];
    _glow(
      c,
      Offset((x + 0.07 * math.sin(t * 0.55 + i * 1.7)) * s.width, (y + 0.05 * math.cos(t * 0.45 + i * 2.3)) * s.height),
      0.95 * s.height,
      cols[i],
      1,
    );
  }
}

/// Mesh B «A fasce».
void _bands(Canvas c, Size s, List<Color> cols, double t) {
  final n = cols.length;
  final a = (155 + 9 * math.sin(t * 0.32)) * math.pi / 180;
  final length = (s.width * math.sin(a)).abs() + (s.height * math.cos(a)).abs();
  final d = Offset(math.sin(a), -math.cos(a)) * (length / 2);
  final colors = <Color>[], stops = <double>[];
  var prev = 0.0;
  void add(double p, Color color) {
    prev = math.min(1, math.max(prev, p));
    stops.add(prev);
    colors.add(color);
  }

  for (var i = 0; i < n; i++) {
    final shift = 0.035 * math.sin(t * 0.4 + i);
    add(i / n + (i > 0 ? 0.07 : 0) + shift, cols[i]);
    add((i + 1) / n - (i < n - 1 ? 0.07 : 0) + shift, cols[i]);
  }
  final center = s.center(Offset.zero);
  c.drawRect(Offset.zero & s, Paint()..shader = ui.Gradient.linear(center - d, center + d, colors, stops));
}

/// Blobs A «Nuvole».
void _clouds(Canvas c, Size s, List<Color> cols, Color base, double t) {
  _fill(c, s, base);
  for (var i = 0; i < cols.length + 2; i++) {
    _glow(
      c,
      Offset(
        (0.5 + 0.46 * math.sin(t * (0.19 + 0.06 * i) + i * 2.1)) * s.width,
        (0.5 + 0.44 * math.cos(t * (0.15 + 0.05 * i) + i * 1.3)) * s.height,
      ),
      (0.34 + 0.1 * ((i * 3) % 4) / 3) * s.height * 0.7,
      cols[i % cols.length],
      0.95,
    );
  }
}

/// Blobs B «Gocce»: soft circles whose sum is cut at half alpha, so they keep
/// a sharp edge and melt where they touch (the mockup's `goo` filter).
void _drops(Canvas c, Size s, List<Color> cols, Color base, double t) {
  c.saveLayer(
    Offset.zero & s,
    Paint()
      ..colorFilter = const ColorFilter.matrix([
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 1, 0, 0, //
        0, 0, 0, 24, -11 * 255, //
      ]),
  );
  for (var i = 0; i < cols.length + 4; i++) {
    final r = (0.34 + 0.1 * ((i * 5) % 4) / 3) * s.width;
    final at = Offset(
      (0.5 + 0.3 * math.sin(t * (0.23 + 0.05 * i) + i * 2.4)) * s.width,
      (0.5 + 0.3 * math.cos(t * (0.17 + 0.04 * i) + i * 1.1)) * s.height,
    );
    // The cut un-premultiplies 8-bit pixels and can round a channel up: a
    // little towards the page keeps it within the limit.
    final color = Color.lerp(cols[i % cols.length], base, 0.06)!;
    c.drawRect(
      Rect.fromCircle(center: at, radius: r),
      Paint()..shader = ui.Gradient.radial(at, r, [color, color.withValues(alpha: 0)]),
    );
  }
  c.restore();
}

/// Waves A «Strati».
void _layers(Canvas c, Size s, List<Color> cols, Color base, double t) {
  c.drawRect(
    Offset.zero & s,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, s.height),
        [base, Color.lerp(base, cols[0], 0.5)!, cols[0]],
        const [0, 0.55, 1],
      ),
  );
  for (var i = 0; i < 4; i++) {
    final y0 = s.height * (0.3 + 0.16 * i), amp = 12.0 + 9 * i;
    final k = 2 * math.pi / (s.width * (0.95 - 0.13 * i));
    final phase = t * (0.45 + 0.12 * i) * (i.isOdd ? -1 : 1) + i * 1.7;
    final path = Path()..moveTo(0, s.height);
    for (var x = 0.0; x <= s.width + 6; x += 6) {
      path.lineTo(x, y0 + amp * math.sin(k * x + phase) + amp * 0.5 * math.sin(2.3 * k * x - phase * 0.7));
    }
    path
      ..lineTo(s.width, s.height)
      ..close();
    c.drawPath(path, Paint()..color = cols[(i + 1) % cols.length].withValues(alpha: 0.9));
  }
}

/// Waves B «Linee di livello».
void _contours(Canvas c, Size s, List<Color> cols, Color base, double t) {
  const lines = 26;
  final n = cols.length;
  c.drawRect(
    Offset.zero & s,
    Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, s.height), [base, Color.lerp(base, cols[0], 0.55)!]),
  );
  for (var k = 0; k < lines; k++) {
    final f = k / (lines - 1) * (n - 1);
    final i = math.min(n - 2, f.floor());
    final y0 = (k + 1) / (lines + 1) * s.height;
    final amp = 8 + 26 * math.sin(math.pi * k / (lines - 1));
    final path = Path();
    for (var x = 0.0; x <= s.width + 6; x += 6) {
      final y = y0 + amp * math.sin(x * 0.018 + k * 0.32 + t * 0.6) + amp * 0.4 * math.sin(x * 0.041 - k * 0.2 - t * 0.4);
      x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..color = Color.lerp(cols[i], cols[i + 1], f - i)!,
    );
  }
}

/// A picture file prepared to sit under text.
typedef PictureJob = ({
  String path,

  /// The size wanted (the picture covers it), or null for the file's own.
  (int, int)? pixels,

  /// Blur radius in pixels of the result; 0 = none.
  double sigma,

  /// The mockup's `saturate(1.9)` of the blurred cover.
  bool vivid,

  /// Laid over the picture before the limit (the dim, or the intensity veil).
  Color overlay,
  int min,
  int max,
  bool squeeze,
});

List<double> _saturation(double s) => [
  0.213 + 0.787 * s, 0.715 - 0.715 * s, 0.072 - 0.072 * s, 0, 0, //
  0.213 - 0.213 * s, 0.715 + 0.285 * s, 0.072 - 0.072 * s, 0, 0, //
  0.213 - 0.213 * s, 0.715 - 0.715 * s, 0.072 + 0.928 * s, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// Decodes, draws and holds every channel within [PictureJob.min]..max, once
/// and off the UI thread. Null (logged) when the file cannot be read.
Future<ui.Image?> renderPicture(PictureJob job, Color base) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? source, drawn;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(await File(job.path).readAsBytes());
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    var w = descriptor.width, h = descriptor.height;
    if (job.pixels case (final pw, final ph)) (w, h) = (pw, ph);
    final shrink = math.min(1.0, math.max(w / descriptor.width, h / descriptor.height));
    codec = await descriptor.instantiateCodec(
      targetWidth: math.max(1, (descriptor.width * shrink).round()),
      targetHeight: math.max(1, (descriptor.height * shrink).round()),
    );
    source = (await codec.getNextFrame()).image;
    final from = Size(source.width.toDouble(), source.height.toDouble());
    final to = Size(w.toDouble(), h.toDouble());
    final crop = applyBoxFit(BoxFit.cover, from, to).source;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    // The page colour shows through a see-through picture.
    _fill(canvas, to, base);
    canvas.drawImageRect(
      source,
      Alignment.center.inscribe(crop, Offset.zero & from),
      Offset.zero & to,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = job.vivid ? ColorFilter.matrix(_saturation(1.9)) : null
        ..imageFilter = job.sigma > 0
            ? ui.ImageFilter.blur(sigmaX: job.sigma, sigmaY: job.sigma, tileMode: ui.TileMode.clamp)
            : null,
    );
    _fill(canvas, to, job.overlay);
    final picture = recorder.endRecording();
    drawn = await picture.toImage(w, h);
    picture.dispose();
    final data = await drawn.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return null;
    final Uint8List rgba = await compute(clampChannels, (
      rgba: data.buffer.asUint8List(),
      min: job.min,
      max: job.max,
      squeeze: job.squeeze,
    ));
    final out = await ui.ImmutableBuffer.fromUint8List(rgba);
    final raw = ui.ImageDescriptor.raw(out, width: w, height: h, pixelFormat: ui.PixelFormat.rgba8888);
    final decoder = await raw.instantiateCodec();
    try {
      return (await decoder.getNextFrame()).image;
    } finally {
      decoder.dispose();
      raw.dispose();
      out.dispose();
    }
  } on Object catch (e, st) {
    AppLog.w('background picture not drawn: ${job.path}', e, st);
    return null;
  } finally {
    drawn?.dispose();
    source?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}
