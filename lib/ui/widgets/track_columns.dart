// Column widths shared by the rows and the table header (no other widget imports here: outside the import cycle).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart' show trackRowExtentOf;
import '../theme/tokens.dart';

/// Whether a row [maxWidth] wide shows its columns (the table layout).
bool trackRowWide(BuildContext context, double maxWidth) =>
    MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint && maxWidth >= 520;

/// Width of the track number column: grows with large text, so three digits are not cut.
double trackNumberWidth(BuildContext context, {required bool wide}) => math.max(
  wide ? 40.0 : 28.0,
  MediaQuery.textScalerOf(context).scale(Theme.of(context).textTheme.labelSmall?.fontSize ?? 11) * 2,
);

/// Album rows of a phone at large text: a title of up to two lines, the length on the line under it.
bool albumRowLarge(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) >= 15 && MediaQuery.sizeOf(context).width < CcDims.wideBreakpoint;

/// Row height of an album list: compute it once per page.
double albumRowExtentOf(BuildContext context, bool compact) {
  final extent = trackRowExtentOf(context, compact);
  if (!albumRowLarge(context)) return extent;
  double line(TextStyle? style) {
    final p = TextPainter(
      text: TextSpan(text: ' ', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    );
    final h = p.preferredLineHeight;
    p.dispose();
    return h;
  }

  final theme = Theme.of(context).textTheme;
  return math.max(extent, 2 * line(theme.bodyLarge) + line(theme.bodyMedium) + CcDims.gap8);
}
