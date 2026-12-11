// Phase 222 (F-708, D-887): the destructive colour is not the accent, also when the accent is red.
import 'package:codecore/core/theme/palette.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final id in AppThemeId.values) {
    test('${id.name}: danger reads on the page and apart from every accent', () {
      for (final accent in CcAccent.values) {
        final c = buildPalette(id, accent);
        for (final surface in [c.bg, c.surface1, c.surface2, c.surface3]) {
          expect(contrastRatio(c.danger, surface), greaterThanOrEqualTo(4.5), reason: '${accent.name} on $surface');
        }
        expect(c.danger, isNot(c.accent));
        if (accent == CcAccent.rosso) expect(contrastRatio(c.danger, c.accent), greaterThanOrEqualTo(1.3), reason: 'danger vs the red accent');
      }
    });
  }
}
