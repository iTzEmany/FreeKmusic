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
    accent: mutedOnLayer(page.copyWith(textMuted: c.accent), l2),
    accentSoft: mutedOnLayer(page.copyWith(textMuted: c.accentSoft), l2),
    accentText: mutedOnLayer(page.copyWith(textMuted: c.accentText), l2),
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
    dividerTheme: base.dividerTheme.copyWith(color: l3),
    textButtonTheme: TextButtonThemeData(
      style: base.textButtonTheme.style?.copyWith(foregroundColor: TextButton.styleFrom(foregroundColor: cc.accentSoft).foregroundColor),
    ),
    // The border is the only shape of an outlined button: 3:1 at least.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style?.copyWith(side: WidgetStatePropertyAll(BorderSide(color: muted))),
    ),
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
