import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/core/theme/palette.dart';
import 'package:codecore/ui/theme/cover_tint.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _ratio(Color a, Color b) {
  final l1 = a.computeLuminance(), l2 = b.computeLuminance();
  return (l1 > l2 ? l1 + 0.05 : l2 + 0.05) / ((l1 > l2 ? l2 : l1) + 0.05);
}

double _min(double a, double b) => a < b ? a : b;

void main() {
  test('muted text on every layer of a light shared page stays at 4.5:1, whatever the cover tint', () {
    var worst = 99.0, before = 99.0;
    for (var h = 0; h < 360; h += 3) {
      for (final s in [0.0, 0.5, 1.0]) {
        for (final l in [0.1, 0.3, 0.5, 0.7, 0.9]) {
          final page = heroTint(HSLColor.fromAHSL(1, h.toDouble(), s, l).toColor(), CcColors.chiaro.heroBase, light: true);
          final cc = CcColors.chiaro.copyWith(bg: page);
          final muted = mutedOnLayer(cc, pageLayer(cc, 1));
          for (var step = 0; step < 2; step++) {
            final r = _ratio(muted, pageLayer(cc, step));
            if (r < worst) worst = r;
            before = _min(before, _ratio(cc.textMuted, pageLayer(cc, 1)));
          }
        }
      }
    }
    expect(before, lessThan(4.5)); // the plain muted colour fails on the lightest covers
    expect(worst, greaterThanOrEqualTo(4.5));
  });

  test('the fallback page colour keeps text 7:1 and muted text 4.5:1 in every theme', () {
    for (final id in AppThemeId.values) {
      final base = buildPalette(id, CcAccent.viola);
      final cc = base.copyWith(bg: fallbackPageTint(base));
      for (var step = 0; step < 2; step++) {
        final layer = pageLayer(cc, step);
        expect(_ratio(cc.text, layer), greaterThanOrEqualTo(7), reason: '$id text l$step');
        expect(_ratio(mutedOnLayer(cc, pageLayer(cc, 1)), layer), greaterThanOrEqualTo(4.5), reason: '$id muted l$step');
      }
    }
  });
}
