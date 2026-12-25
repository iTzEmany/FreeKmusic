import 'package:material_ui/material_ui.dart';

import '../../core/theme/cc_colors.dart' show CcColors;
import '../theme/cover_tint.dart' show mutedOnLayer, pageLayer;

/// The theme of the sheet, the docked panel and the lyrics edge of a player tinted [tint]: surfaces,
/// lines and secondary text derived from it (mockup `--page`, `--l1`, `--l2`, `--line`).
ThemeData panelTheme(ThemeData base, Color? tint) {
  if (tint == null) return base;
  final c = base.extension<CcColors>()!;
  final page = c.copyWith(bg: tint);
  final l1 = pageLayer(page, 0), l2 = pageLayer(page, 1), l3 = pageLayer(page, 2);
  // Readable on the strongest fill (the current lyrics line), so on the sheet too.
  final muted = mutedOnLayer(page, l2);
  final cc = CcColors(
    bg: tint,
    surface1: l1,
    surface2: l2,
    surface3: l3,
    accent: c.accent,
    accentSoft: mutedOnLayer(page.copyWith(textMuted: c.accentSoft), l2),
    onAccent: c.onAccent,
    text: c.text,
    textMuted: muted,
    textFaint: muted,
    heroBase: c.heroBase,
    error: c.error,
    isLight: c.isLight,
  );
  final t = base.textTheme;
  return base.copyWith(
    extensions: [cc],
    dividerColor: l3,
    colorScheme: base.colorScheme.copyWith(
      surfaceContainerLow: l1,
      surfaceContainer: l1,
      surfaceContainerHigh: l2,
      surfaceContainerHighest: l3,
      onSurfaceVariant: muted,
      outline: muted,
      outlineVariant: l3,
    ),
    textTheme: t.copyWith(
      bodyMedium: t.bodyMedium?.copyWith(color: muted),
      bodySmall: t.bodySmall?.copyWith(color: muted),
      labelMedium: t.labelMedium?.copyWith(color: muted),
      labelSmall: t.labelSmall?.copyWith(color: muted),
    ),
  );
}
