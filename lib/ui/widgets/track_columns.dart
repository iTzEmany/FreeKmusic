// Column widths shared by the rows and the table header (no other widget imports here: outside the import cycle).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Whether a row [maxWidth] wide shows its columns (the table layout).
bool trackRowWide(BuildContext context, double maxWidth) =>
    MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint && maxWidth >= 520;

/// Width of the track number column: grows with large text, so three digits are not cut.
double trackNumberWidth(BuildContext context, {required bool wide}) => math.max(
  wide ? 40.0 : 28.0,
  MediaQuery.textScalerOf(context).scale(Theme.of(context).textTheme.labelSmall?.fontSize ?? 11) * 2,
);
