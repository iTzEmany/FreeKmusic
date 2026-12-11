// Phase 222 (F-404): every text/background and component/background token pair, in every theme and accent.
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/core/theme/palette.dart';
import 'package:flutter/painting.dart';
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
}
