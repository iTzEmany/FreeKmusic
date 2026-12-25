// Fase 253 (F-1592): the secondary text reads on the worst point of every colour background.
import 'dart:typed_data';

import 'package:codecore/core/theme/background_contrast.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/core/theme/custom_theme.dart';
import 'package:codecore/core/theme/palette.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const _covers = {
  'vivid yellow': [Color(0xFFFFE94A), Color(0xFFFFF8C2), Color(0xFFFFD21F), Color(0xFFFFFFFF)],
  'near black': [Color(0xFF0A0A0C), Color(0xFF1E1B2E), Color(0xFF3A1D12), Color(0xFF0E2030)],
  'grey': [Color(0xFF777777), Color(0xFF999999), Color(0xFF555555), Color(0xFFBBBBBB)],
  'light': [Color(0xFFE8D5B5), Color(0xFFB5C99A), Color(0xFFF2A07B), Color(0xFF8FB8DE)],
  'dark': [Color(0xFF3A1D12), Color(0xFF1B2550), Color(0xFF7A1F3D), Color(0xFF2E3B1F)],
  'saturated': [Color(0xFFFF0000), Color(0xFF00FF00), Color(0xFF0000FF), Color(0xFFFF00FF)],
};

/// Every blend of [colors] on a grid: what a painter can put on screen.
Iterable<Color> _blends(List<Color> colors) sync* {
  for (var i = 0; i < colors.length; i++) {
    for (var j = i; j < colors.length; j++) {
      for (var k = j; k < colors.length; k++) {
        for (var a = 0; a <= 8; a++) {
          for (var b = 0; a + b <= 8; b++) {
            yield Color.lerp(
              colors[k],
              Color.lerp(colors[i], colors[j], a + b == 0 ? 0 : b / (a + b)),
              (a + b) / 8,
            )!;
          }
        }
      }
    }
  }
}

void main() {
  const kinds = [ThemeBackgroundKind.mesh, ThemeBackgroundKind.blobs, ThemeBackgroundKind.waves, ThemeBackgroundKind.cover];
  for (final base in AppThemeId.values) {
    for (final kind in kinds) {
      test('${base.name} ${kind.name}: muted and faint ≥ 4.5 on the worst point', () {
        for (final MapEntry(:key, :value) in _covers.entries) {
          for (final (variant, intensity) in [(0, 0.3), (1, 1.0)]) {
            final bg = ThemeBackground(kind: kind, colors: value, variant: variant, intensity: intensity);
            final c = CustomTheme(id: 't', name: 'T', base: base, background: bg).resolve();
            final safe = safeBackgroundColors(bg, c, cover: value);
            expect(safe, hasLength(4));
            for (final w in _blends([...safe, c.bg])) {
              expect(contrastRatio(c.textMuted, w), greaterThanOrEqualTo(4.5), reason: '$key $intensity $w');
              expect(contrastRatio(c.textFaint, w), greaterThanOrEqualTo(4.5), reason: key);
            }
            expect(hasLowContrastText(c, background: bg, cover: value), isFalse, reason: key);
          }
        }
      });
    }
  }

  test('a theme with its own colours keeps the guarantee', () {
    const bg = ThemeBackground(kind: ThemeBackgroundKind.mesh, colors: [Color(0xFFFF0000), Color(0xFF00FFFF)]);
    for (final (page, text) in const [
      (Color(0xFF3D6B4F), Color(0xFFE0E0E0)),
      (Color(0xFF808080), Color(0xFF777777)),
      (Color(0xFFFFE94A), Color(0xFF332200)),
    ]) {
      final c = const CustomTheme(id: 't', name: 'T', background: bg)
          .withColor(CcToken.bg, page)
          .withColor(CcToken.text, text)
          .resolve();
      for (final w in _blends([...safeBackgroundColors(bg, c), c.bg])) {
        expect(contrastRatio(c.textMuted, w), greaterThanOrEqualTo(4.5), reason: '$page $w');
      }
    }
  });

  test('a colour within the limit is kept, one over it keeps its hue', () {
    const bg = ThemeBackground(
      kind: ThemeBackgroundKind.mesh,
      colors: [Color(0xFF301030), Color(0xFFFFE94A)],
      intensity: 1,
    );
    final safe = safeBackgroundColors(bg, const CustomTheme(id: 't', name: 'T', background: bg).resolve());
    expect(safe[0], bg.colors[0]);
    expect(HSLColor.fromColor(safe[1]).hue, closeTo(HSLColor.fromColor(bg.colors[1]).hue, 12));
    expect(safe[1].computeLuminance(), lessThan(0.2));
  });

  test('existing kinds keep today\'s colours and have no safe colours', () {
    const two = [Color(0xFF112233), Color(0xFF445566)];
    for (final b in const [
      ThemeBackground(),
      ThemeBackground(kind: ThemeBackgroundKind.gradient, gradientEnd: Color(0xFF401020), colors: two),
      ThemeBackground(kind: ThemeBackgroundKind.image, imagePath: 'x', colors: two),
      ThemeBackground(kind: ThemeBackgroundKind.mesh, colors: [Color(0xFF112233)]),
    ]) {
      for (final base in AppThemeId.values) {
        final c = CustomTheme(id: 't', name: 'T', base: base, background: b).resolve();
        final plain = CustomTheme(id: 't', name: 'T', base: base).resolve();
        expect((c.textMuted, c.textFaint), (plain.textMuted, plain.textFaint));
        expect(safeBackgroundColors(b, c), isEmpty);
      }
    }
  });

  test('a light gradient end or picture point raises the warning', () {
    final c = const CustomTheme(id: 't', name: 'T').resolve();
    const g = ThemeBackground(kind: ThemeBackgroundKind.gradient, gradientEnd: Color(0xFFFFFFFF));
    expect(hasLowContrastText(c), isFalse);
    expect(hasLowContrastText(c, background: g), isTrue);
    const img = ThemeBackground(kind: ThemeBackgroundKind.image, imagePath: 'x');
    final px = Uint8List.fromList([0, 0, 0, 255, 255, 255, 255, 255]);
    expect(worstPixel(px, 0.5, c.textMuted, c.bg), const Color(0xFF808080));
    expect(worstPixel(px, 0, CcColors.chiaro.textMuted, CcColors.chiaro.bg), const Color(0xFF000000));
    expect(hasLowContrastText(c, background: img, imagePoint: worstPixel(px, 0, c.textMuted, c.bg)), isTrue);
  });

  test('clamped channels of a picture stay within the limit, alpha kept', () {
    for (final base in AppThemeId.values) {
      const bg = ThemeBackground(kind: ThemeBackgroundKind.cover);
      final c = CustomTheme(id: 't', name: 'T', base: base, background: bg).resolve();
      final (:min, :max) = channelLimits(c);
      final out = clampChannels((rgba: Uint8List.fromList([255, 255, 255, 7, 0, 0, 0, 9, 255, 0, 255, 255]), min: min, max: max, squeeze: false));
      expect([out[3], out[7]], [7, 9]);
      for (var i = 0; i < out.length; i += 4) {
        expect(contrastRatio(c.textMuted, Color.fromARGB(255, out[i], out[i + 1], out[i + 2])), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('on colour themes the default violet stays a violet; only its text use is lightened', () {
    const bg = ThemeBackground(kind: ThemeBackgroundKind.mesh, colors: [Color(0xFFFF7A59), Color(0xFF2B9EB3)]);
    final c = const CustomTheme(id: 't', name: 'T', background: bg).resolve();
    expect(HSLColor.fromColor(c.accent).lightness, lessThan(HSLColor.fromColor(c.accentText).lightness));
    expect(HSLColor.fromColor(c.accent).lightness, lessThan(0.85));
    final plain = const CustomTheme(id: 't', name: 'T').resolve();
    expect((plain.accent, plain.accentText), (CcColors.notte.accent, CcColors.notte.accent));
    expect(const CustomTheme(id: 't', name: 'T', background: bg).encode(), isNot(contains('accentText')));
  });

  test('accent (fills) 3:1, accent text, accentSoft and error 4.5:1 on colour themes; buttons too', () {
    const white = [Color(0xFFFFFFFF), Color(0xFF000000), Color(0xFFFFE94A)];
    for (final base in AppThemeId.values) {
      const bg = ThemeBackground(kind: ThemeBackgroundKind.mesh, colors: white, intensity: 1);
      for (final accent in [null, const Color(0xFF200060), const Color(0xFFFFEE88)]) {
        var theme = CustomTheme(id: 't', name: 'T', base: base, background: bg);
        if (accent != null) theme = theme.withColor(CcToken.accent, accent);
        final c = theme.resolve();
        for (final w in _blends([...safeBackgroundColors(bg, c), c.bg])) {
          expect(contrastRatio(c.accent, w), greaterThanOrEqualTo(3), reason: '${base.name} $accent fill on $w');
          for (final token in [c.accentText, c.accentSoft, c.error]) {
            expect(contrastRatio(token, w), greaterThanOrEqualTo(4.5), reason: '${base.name} $accent $token on $w');
          }
        }
        expect(contrastRatio(c.onAccent, c.accent), greaterThanOrEqualTo(4.5), reason: '${base.name} $accent');
      }
    }
  });

  test('a weak primary text is within the limit of the colours too', () {
    const bg = ThemeBackground(
      kind: ThemeBackgroundKind.mesh,
      colors: [Color(0xFFFF0000), Color(0xFFFFFF00)],
      intensity: 1,
    );
    final theme = const CustomTheme(id: 't', name: 'T', background: bg)
        .withColor(CcToken.bg, const Color(0xFF000000))
        .withColor(CcToken.text, const Color(0xFF757575))
        .withColor(CcToken.textMuted, const Color(0xFFFFFFFF));
    final c = theme.resolve();
    for (final w in _blends([...safeBackgroundColors(bg, c), c.bg])) {
      expect(contrastRatio(c.text, w), greaterThanOrEqualTo(4.5), reason: '$w');
    }
    const g = ThemeBackground(kind: ThemeBackgroundKind.gradient, gradientEnd: Color(0xFF3A3A3A));
    final dim = c.copyWith(textMuted: const Color(0xFFFFFFFF), bg: const Color(0xFF000000));
    expect(hasLowContrastText(dim, background: g), isTrue, reason: 'muted reads, the primary text does not');
  });

  test('a see-through picture point shows the page colour', () {
    final clear = Uint8List.fromList([0, 0, 0, 0]);
    final c = CcColors.chiaro;
    expect(worstPixel(clear, 0, c.textMuted, c.bg), c.bg);
  });

  test('«clamped» is written only for a new picture, and goes with it', () {
    const old = ThemeBackground(kind: ThemeBackgroundKind.image, imagePath: 'x');
    expect(old.toJson().containsKey('clamped'), isFalse);
    final picked = old.copyWith(clamped: true);
    expect(picked.toJson()['clamped'], isTrue);
    expect(ThemeBackground.fromJson(picked.toJson()), picked);
    expect(picked.copyWith(clearImage: true).clamped, isFalse);
  });
}
