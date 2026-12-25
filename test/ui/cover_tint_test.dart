// ignore_for_file: deprecated_member_use
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:codecore/ui/theme/cover_tint.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

Uint8List _solid(int r, int g, int b, {int n = 16}) => Uint8List.fromList([
      for (var i = 0; i < n; i++) ...[r, g, b, 255]
    ]);

double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final l1 = _lum(a), l2 = _lum(b);
  return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05);
}

void main() {
  test('the palette has one colour per area, the biggest first; greys are one', () {
    expect(paletteFromPixels(_solid(220, 30, 40)), [const Color.fromARGB(255, 220, 30, 40)]);
    final four = Uint8List.fromList([
      ..._solid(220, 30, 40, n: 40),
      ..._solid(30, 200, 60, n: 30),
      ..._solid(30, 60, 220, n: 20),
      ..._solid(128, 128, 128, n: 6),
      ..._solid(250, 250, 250, n: 6),
    ]);
    final p = paletteFromPixels(four);
    expect(p, const [
      Color.fromARGB(255, 220, 30, 40),
      Color.fromARGB(255, 30, 200, 60),
      Color.fromARGB(255, 30, 60, 220),
    ], reason: 'greys give nothing when there are colours');
    expect(paletteFromPixels(Uint8List.fromList([1, 2, 3, 0])), isEmpty);
  });

  test('generated covers: a vivid minority wins over a dark border, a grey cover stays grey', () async {
    Future<List<Color>> palette(Color border, Color? centre, {Color? other}) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..drawColor(border, BlendMode.src);
      if (centre != null) canvas.drawRect(const Rect.fromLTWH(7, 7, 10, 10), Paint()..color = centre);
      if (other != null) canvas.drawRect(const Rect.fromLTWH(0, 0, 24, 12), Paint()..color = other);
      final image = await recorder.endRecording().toImage(24, 24);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return paletteFromPixels(data!.buffer.asUint8List());
    }

    const red = Color(0xFFE02030);
    expect(await palette(const Color(0xFF1C1C1C), red), [red]);
    // A large muted brown does not come before the vivid centre.
    expect((await palette(const Color(0xFF5A4038), red)).first, red);
    expect(await palette(const Color(0xFF808080), const Color(0xFF909090)), hasLength(1));
    final grey = (await palette(const Color(0xFF808080), null)).single;
    expect(HSVColor.fromColor(grey).saturation, 0);
    final blackAndWhite = (await palette(const Color(0xFF000000), null, other: const Color(0xFFFFFFFF))).single;
    expect(HSVColor.fromColor(blackAndWhite).saturation, 0);
    expect(await palette(red, null), [red]);
  });

  test('two shades astride a hue bucket edge are one colour', () {
    final red = Uint8List.fromList([..._solid(220, 30, 34), ..._solid(220, 34, 30)]);
    expect(paletteFromPixels(red), hasLength(1));
  });

  test('palette and tint of a cover come from one read; no file gives empty', () async {
    final dir = tempDir();
    final file = File('${dir.path}/c.png');
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xFFDC1E28), BlendMode.src);
    final image = await recorder.endRecording().toImage(48, 48);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    file.writeAsBytesSync(png!.buffer.asUint8List());
    var reads = 0;
    final c = ProviderContainer(overrides: [
      coverThumbProvider.overrideWith((ref, key) {
        reads++;
        return key == 'a' ? file : null;
      }),
    ]);
    addTearDown(c.dispose);
    final tint = await c.read(coverTintProvider('a').future);
    expect(tint!.r, greaterThan(tint.g));
    expect(await c.read(coverPaletteProvider('a').future), hasLength(1));
    expect(reads, 1);
    expect(await c.read(coverPaletteProvider('none').future), isEmpty);
  });

  test('colours of the last covers stay, older ones are freed', () async {
    final c = ProviderContainer(overrides: [coverThumbProvider.overrideWith((ref, key) => null)]);
    addTearDown(c.dispose);
    Future<void> show(String key) async {
      final tint = c.listen(coverTintProvider(key), (_, _) {});
      final palette = c.listen(coverPaletteProvider(key), (_, _) {});
      await c.read(coverTintProvider(key).future);
      await c.read(coverPaletteProvider(key).future);
      tint.close();
      palette.close();
      await c.pump();
    }

    for (var i = 0; i <= kKeptCovers; i++) {
      await show('k$i');
      if (i == kKeptCovers ~/ 2) await show('k0'); // used again: it stays
    }
    await c.pump();
    expect(c.exists(coverTintProvider('k0')), isTrue);
    expect(c.exists(coverTintProvider('k1')), isFalse);
    expect(c.exists(coverPaletteProvider('k1')), isFalse);
    expect(c.exists(coverTintProvider('k$kKeptCovers')), isTrue);
  });

  test('red cover gives a red tint', () {
    final t = tintFromPixels(_solid(220, 30, 40))!;
    expect(t.r, greaterThan(t.g));
    expect(t.r, greaterThan(t.b));
  });

  test('black, white and transparent pixels give no tint', () {
    expect(tintFromPixels(_solid(0, 0, 0)), isNull);
    expect(tintFromPixels(_solid(255, 255, 255)), isNull);
    expect(tintFromPixels(Uint8List.fromList([200, 10, 10, 0, 200, 10, 10, 0])),
        isNull);
  });

  test('saturated pixels weigh more than grey ones', () {
    final mix = Uint8List.fromList([
      ...List.generate(8, (_) => [128, 128, 128, 255]).expand((e) => e),
      ...List.generate(2, (_) => [220, 20, 20, 255]).expand((e) => e),
    ]);
    final t = tintFromPixels(mix)!;
    expect(t.r, greaterThan(t.g + 0.1));
  });

  test('heroTint keeps lightness in range and text contrast ≥ 7', () {
    final base = CcColors.notte.heroBase;
    for (final c in [
      const Color(0xFFFF0000),
      const Color(0xFFFFFF00),
      const Color(0xFF00FFFF),
      const Color(0xFFFFFFFF),
      const Color(0xFF101010),
    ]) {
      final t = heroTint(c, base);
      final l = HSLColor.fromColor(t).lightness;
      expect(l, lessThanOrEqualTo(0.301));
      expect(_contrast(CcColors.notte.text, t), greaterThanOrEqualTo(7));
    }
  });

  test('on the light theme the tint is pale and the dark text keeps ≥ 7:1', () {
    final base = CcColors.chiaro.heroBase;
    for (final c in [
      const Color(0xFFFF0000),
      const Color(0xFFFFFF00),
      const Color(0xFF00FFFF),
      const Color(0xFF0000FF),
      const Color(0xFFFFFFFF),
      const Color(0xFF101010),
    ]) {
      final t = heroTint(c, base, light: true);
      expect(HSLColor.fromColor(t).lightness, greaterThanOrEqualTo(0.799));
      expect(_contrast(CcColors.chiaro.text, t), greaterThanOrEqualTo(7));
    }
  });
}

