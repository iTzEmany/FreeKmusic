import 'dart:typed_data';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;

import '../../core/app_log.dart';
import '../../core/theme/cc_colors.dart' show CcColors;
import '../widgets/cover_image.dart';
import 'tokens.dart';

/// Average colour of an RGBA buffer, weighted by saturation and ignoring
/// near-black / near-white pixels; null when nothing useful is left.
Color? tintFromPixels(Uint8List rgba) {
  var r = 0.0, g = 0.0, b = 0.0, w = 0.0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < 128) continue;
    final pr = rgba[i] / 255, pg = rgba[i + 1] / 255, pb = rgba[i + 2] / 255;
    final hi = [pr, pg, pb].reduce((a, c) => a > c ? a : c);
    final lo = [pr, pg, pb].reduce((a, c) => a < c ? a : c);
    final light = (hi + lo) / 2;
    if (light < 0.08 || light > 0.94) continue;
    final sat = hi == lo ? 0.0 : (hi - lo) / (1 - (2 * light - 1).abs());
    final weight = 0.05 + sat;
    r += pr * weight;
    g += pg * weight;
    b += pb * weight;
    w += weight;
  }
  if (w <= 0) return null;
  return Color.from(alpha: 1, red: r / w, green: g / w, blue: b / w);
}

/// Up to four colours of an RGBA buffer, the strongest first: pixels are
/// grouped by hue in 30° buckets (greys, near-black and near-white in one) and
/// each pixel counts by its colourfulness, so a dark border does not dull a
/// vivid centre. Greys are given only by a cover with (almost) nothing else.
List<Color> paletteFromPixels(Uint8List rgba) {
  const greys = 12;
  // Per bucket: weighted r, g, b, total weight, pixels.
  final sums = List.generate(greys + 1, (_) => [0.0, 0.0, 0.0, 0.0, 0.0]);
  var total = 0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < 128) continue;
    final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
    final hsv = HSVColor.fromColor(Color.fromARGB(255, r, g, b));
    final grey = hsv.saturation < 0.2 || hsv.value < 0.15;
    final chroma = hsv.saturation * hsv.value;
    // Squared: many dull pixels must not outvote a few vivid ones.
    final w = grey ? 1.0 : chroma * chroma;
    final s = sums[grey ? greys : hsv.hue ~/ 30 % greys];
    s[0] += r * w;
    s[1] += g * w;
    s[2] += b * w;
    s[3] += w;
    s[4]++;
    total++;
  }
  final coloured = total - sums[greys][4];
  // Under 4 % is the blur between two areas, not a colour of the cover.
  final kept = coloured > total * 0.04
      ? sums.take(greys).where((s) => s[4] > coloured * 0.04).toList()
      : [if (total > 0) sums[greys]];
  kept.sort((a, b) => b[3].compareTo(a[3]));
  final out = <Color>[];
  for (final s in kept) {
    final r = (s[0] / s[3]).round(), g = (s[1] / s[3]).round(), b = (s[2] / s[3]).round();
    // A hue on the edge of a bucket falls in two: they are one colour.
    bool same(Color x) =>
        (x.r * 255 - r).abs() < 24 && (x.g * 255 - g).abs() < 24 && (x.b * 255 - b).abs() < 24;
    if (out.length < 4 && !out.any(same)) out.add(Color.fromARGB(255, r, g, b));
  }
  return out;
}

/// Highest luminance that keeps the primary text (`#F4F0FA`) at ≥ 7:1.
const _maxHeroLuminance = 0.08;

/// [from] pulled towards [to] just enough to reach a [min]:1 contrast on [on].
Color _readable(Color from, Color to, Color on, double min) {
  double ratio(Color a) {
    final x = a.computeLuminance(), y = on.computeLuminance();
    return (x > y ? x + 0.05 : y + 0.05) / ((x > y ? y : x) + 0.05);
  }

  var c = from;
  for (var t = 0.0; t <= 1 && ratio(c) < min; t += 0.05) {
    c = Color.lerp(from, to, t)!;
  }
  return c;
}

/// The muted text colour of [cc] for the shared pages: [CcColors.textMuted] pulled towards [CcColors.text] just
/// enough to keep 4.5:1 over [layer] (the light page's tinted tiles are darker than the plain surface it was made for).
Color mutedOnLayer(CcColors cc, Color layer) => _readable(cc.textMuted, cc.text, layer, 4.5);

/// The accent of the ring on [page] (the player's cover tint): 3:1 at least.
Color ringArcColor(CcColors cc, Color page) => _readable(cc.accent, cc.text, page, 3.05);

/// Lowest luminance that keeps the dark text of the light theme (`#1B1427`)
/// at ≥ 7:1.
const _minLightHeroLuminance = 0.42;

/// Pulls [c] towards the base violet and clamps lightness to at most 0.30
/// (at least 0.16 unless a bright hue like yellow needs to go darker to keep
/// the primary text at ≥ 7:1 contrast). With [light] it is the other way
/// round: pale, lightness at least 0.80, for the dark text of the light theme.
Color heroTint(Color c, Color base, {bool light = false}) {
  final mixed = Color.lerp(c, base, 0.45)!;
  final hsl = HSLColor.fromColor(mixed);
  if (light) {
    final pale = hsl.withSaturation(hsl.saturation.clamp(0.0, 0.7));
    var l = hsl.lightness.clamp(0.80, 0.92);
    var out = pale.withLightness(l).toColor();
    while (out.computeLuminance() < _minLightHeroLuminance && l < 0.98) {
      l += 0.01;
      out = pale.withLightness(l).toColor();
    }
    return out;
  }
  var l = hsl.lightness.clamp(0.16, 0.30);
  var out = hsl.withLightness(l).toColor();
  while (out.computeLuminance() > _maxHeroLuminance && l > 0.02) {
    l -= 0.01;
    out = hsl.withLightness(l).toColor();
  }
  return out;
}

/// The RGBA pixels of [file] scaled to [width]; decoding runs in the engine's
/// own threads. Null (logged) when it cannot be read.
Future<Uint8List?> readRgba(File file, int width) async {
  try {
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: width);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    frame.image.dispose();
    codec.dispose();
    return data?.buffer.asUint8List();
  } on Object catch (e, st) {
    AppLog.w('cover tint failed', e, st);
    return null;
  }
}

/// How many covers keep their colours once nothing shows them.
const kKeptCovers = 64;

/// What is kept of the last covers shown, the least recently used first.
final _recentCoversProvider = Provider((ref) => <(String, String), KeepAliveLink>{});

/// Keeps this result among the last [kKeptCovers] of its [kind]: not the usual
/// 30 s cache (standards §1), an expired tint flashes the base colour back in the player.
void _keepRecent(Ref ref, String kind, String coverKey) {
  final recent = ref.read(_recentCoversProvider);
  final key = (kind, coverKey);
  final link = ref.keepAlive();
  void touch() {
    recent.remove(key);
    recent[key] = link;
    final same = [for (final k in recent.keys) if (k.$1 == kind) k];
    final over = same.length - kKeptCovers;
    for (final old in same.take(over > 0 ? over : 0)) {
      recent.remove(old)!.close();
    }
  }

  ref.onAddListener(touch);
  touch();
}

/// One read per cover, shared by the tint and the palette.
final _coverPixelsProvider = FutureProvider.autoDispose.family<Uint8List?, String>((ref, coverKey) async {
  _keepRecent(ref, 'pixels', coverKey);
  // 24 px are enough: the thumbnail is read, not the original.
  final file = ref.watch(coverThumbProvider(coverKey));
  return file == null ? null : readRgba(file, 24);
});

/// Tint of one cover, computed once while it is among the last ones shown.
final coverTintProvider = FutureProvider.autoDispose.family<Color?, String>((
  ref,
  coverKey,
) async {
  _keepRecent(ref, 'tint', coverKey);
  final pixels = await ref.watch(_coverPixelsProvider(coverKey).future);
  return pixels == null ? null : tintFromPixels(pixels);
});

/// The colours of one cover for the «cover» background; empty without one.
final coverPaletteProvider = FutureProvider.autoDispose.family<List<Color>, String>((ref, coverKey) async {
  _keepRecent(ref, 'palette', coverKey);
  final pixels = await ref.watch(_coverPixelsProvider(coverKey).future);
  return pixels == null ? const [] : paletteFromPixels(pixels);
});

/// The colour behind a cover: its tint pulled towards the theme's violet,
/// or `heroBase` while loading / without cover.
Color resolvedHeroTint(BuildContext context, WidgetRef ref, String? coverKey) {
  final cc = context.cc;
  final base = cc.heroBase;
  if (coverKey == null) return base;
  final tint = ref.watch(coverTintProvider(coverKey)).value;
  return tint == null ? base : heroTint(tint, base, light: cc.isLight);
}

/// Tint of a picture on the network (a shared page has no local cover), read from a 24 px copy; null when it
/// cannot be loaded. Tests override it.
final urlTintProvider = FutureProvider.autoDispose.family<Color?, String>((ref, url) async {
  final done = Completer<ui.Image?>();
  final stream = ResizeImage(NetworkImage(url), width: 24).resolve(ImageConfiguration.empty);
  late final ImageStreamListener l;
  l = ImageStreamListener(
    (info, _) {
      if (!done.isCompleted) done.complete(info.image.clone());
    },
    onError: (e, st) {
      AppLog.w('url tint failed', e, st);
      if (!done.isCompleted) done.complete(null);
    },
  );
  stream.addListener(l);
  ref.onDispose(() => stream.removeListener(l));
  final image = await done.future;
  if (image == null) return null;
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return data == null ? null : tintFromPixels(data.buffer.asUint8List());
  } finally {
    image.dispose();
  }
});

/// The page colour for [url]'s picture (`heroBase` while it is unknown), as the hero tint of the other pages.
Color? pageTintFor(BuildContext context, WidgetRef ref, String? url) {
  if (url == null) return null;
  final tint = ref.watch(urlTintProvider(url)).value;
  if (tint == null) return null;
  final cc = context.cc;
  return heroTint(tint, cc.heroBase, light: cc.isLight);
}

/// The page colour of a shared page that has no cover picture (yet): the mockup's `--tint` itself (#111B2B dark,
/// #E2EBF6 light).
Color fallbackPageTint(CcColors cc) => cc.isLight ? const Color(0xFFE2EBF6) : const Color(0xFF111B2B);

/// Shared pages (mockup `--l1`, `--l2`, `--line`): the page colour mixed with white (dark) or black (light) by
/// 7/13/16 % or 5/10/16 %, for [step] 0/1/2.
Color pageLayer(CcColors cc, int step) {
  final t = cc.isLight ? const [0.05, 0.10, 0.16][step] : const [0.07, 0.13, 0.16][step];
  return Color.lerp(cc.bg, cc.isLight ? Colors.black : Colors.white, t)!;
}

