// Phase 222 (F-404): every text/background and component/background token pair, in every theme and accent.
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/core/theme/custom_theme.dart' show CcToken;
import 'package:codecore/core/theme/palette.dart';
import 'package:codecore/l10n/app_localizations_en.dart';
import 'package:codecore/ui/screens/settings/theme_editor_screen.dart';
import 'package:codecore/ui/theme/app_theme.dart' show buildThemeFromColors;
import 'package:codecore/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Pair = (String, Color Function(CcColors), Color Function(CcColors));

Color _bg(CcColors c) => c.bg;
Color _s1(CcColors c) => c.surface1;
Color _s2(CcColors c) => c.surface2;

/// Text (and text-like icons) on the page and the surfaces they sit on: 4.5:1.
final _text = <_Pair>[
  ('text/bg', (c) => c.text, _bg),
  ('text/surface1', (c) => c.text, _s1),
  ('text/surface2', (c) => c.text, _s2),
  ('text/surface3', (c) => c.text, (c) => c.surface3),
  ('textMuted/bg', (c) => c.textMuted, _bg),
  ('textMuted/surface1', (c) => c.textMuted, _s1),
  ('textMuted/surface2', (c) => c.textMuted, _s2),
  ('textFaint/bg', (c) => c.textFaint, _bg),
  ('textFaint/surface1', (c) => c.textFaint, _s1),
  ('textFaint/surface2', (c) => c.textFaint, _s2),
  ('accentSoft/bg', (c) => c.accentSoft, _bg),
  ('accentSoft/surface1', (c) => c.accentSoft, _s1),
  ('accentSoft/surface2', (c) => c.accentSoft, _s2),
  ('accent/bg (accent used as text)', (c) => c.accent, _bg),
  ('accent/surface1', (c) => c.accent, _s1),
  ('onAccent/accent (filled button)', (c) => c.onAccent, (c) => c.accent),
  ('error/bg', (c) => c.error, _bg),
  ('error/surface1', (c) => c.error, _s1),
  ('error/surface2', (c) => c.error, _s2),
  ('bg/text (selected chip)', _bg, (c) => c.text),
];

/// Icons, tracks, rings and thumbs on the page: 3:1.
final _component = <_Pair>[
  ('accent/surface2 (switch, ring)', (c) => c.accent, _s2),
  ('textMuted/bg (icon)', (c) => c.textMuted, _bg),
  ('textFaint/bg (outline)', (c) => c.textFaint, _bg),
  ('textFaint/surface1 (outline)', (c) => c.textFaint, _s1),
];

void main() {
  for (final id in AppThemeId.values) {
    for (final accent in CcAccent.values) {
      test('${id.name} + ${accent.name}', () {
        final c = buildPalette(id, accent);
        final low = <String>[];
        for (final (min, pairs) in [(4.5, _text), (3.0, _component)]) {
          for (final (name, fg, bg) in pairs) {
            final r = contrastRatio(fg(c), bg(c));
            if (r < min) low.add('$name ${r.toStringAsFixed(2)} < $min');
          }
        }
        expect(low, isEmpty);
      });
    }
  }

  // Fase 262.3: one style for filters and selectors, in every theme.
  test('chips and segmented buttons are rectangles of radius 8 with readable labels', () {
    for (final id in AppThemeId.values) {
      for (final accent in CcAccent.values) {
        final c = buildPalette(id, accent);
        final theme = buildThemeFromColors(c, false);
        const shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(CcDims.chipRadius)));
        expect(theme.chipTheme.shape, shape);
        expect(theme.segmentedButtonTheme.style!.shape!.resolve({}), shape);
        for (final states in [<WidgetState>{}, {WidgetState.selected}]) {
          final label = WidgetStateProperty.resolveAs<Color?>(theme.chipTheme.labelStyle!.color, states)!;
          final fill = states.isEmpty ? theme.chipTheme.backgroundColor! : theme.chipTheme.selectedColor!;
          expect(contrastRatio(label, fill), greaterThanOrEqualTo(4.5), reason: '${id.name} ${accent.name} $states');
        }
      }
    }
  });

  group('the theme editor warns about danger on a surface', () {
    final l = AppLocalizationsEn();
    ContrastCheck dangerCheck(CcColors c) => contrastChecks(l, c).firstWhere((x) => x.label == l.contrastDangerSurface);

    test('built-in themes pass', () {
      for (final id in AppThemeId.values) {
        expect(dangerCheck(buildPalette(id, CcAccent.rosso)).ok, isTrue, reason: id.name);
      }
    });

    test('a dark-red surface fails and the proposed surface passes', () {
      const n = CcColors.notte;
      const red = Color(0xFFD86A78); // a surface close to the dark theme's danger
      final c = CcColors(bg: n.bg, surface1: red, surface2: n.surface2, surface3: n.surface3, accent: n.accent,
          accentSoft: n.accentSoft, onAccent: n.onAccent, text: n.text, textMuted: n.textMuted,
          textFaint: n.textFaint, heroBase: n.heroBase, error: n.error);
      final check = dangerCheck(c);
      expect(check.ok, isFalse);
      final (token, fixed) = check.fix();
      expect(token, CcToken.surface1);
      expect(contrastRatio(c.danger, fixed), greaterThanOrEqualTo(4.5));
    });
  });

  test('history calendar: the day number reads on every heat level', () {
    for (final id in [AppThemeId.values.first, ...AppThemeId.values]) {
      final c = buildPalette(id, CcAccent.values.first);
      for (var level = 1; level <= 4; level++) {
        final h = c.heat(level);
        expect(contrastRatio(h.text, h.fill), greaterThanOrEqualTo(4.5), reason: '${id.name} level $level');
      }
    }
  });
}
