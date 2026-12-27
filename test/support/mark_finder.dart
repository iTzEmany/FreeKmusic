import 'package:codecore/ui/widgets/cover_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A mark's glyph, whether an [Icon] (header, player) or painted on a row cover.
Finder markIcon(IconData icon) => find.byWidgetPredicate(
  (w) =>
      (w is Icon && w.icon == icon) ||
      (w is CustomPaint && w.foregroundPainter is CoverBadgePainter && (w.foregroundPainter! as CoverBadgePainter).icon == icon),
  description: 'mark $icon',
);
