import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The slivers that follow a pinned header, each clipped (paint and taps) at the header's lower edge:
/// over a page backdrop the header is see-through, so nothing may stay under it.
/// Not for a pinned header that shrinks (the calendar): its own top would be cut.
List<Widget> clipUnderPinned(Iterable<Widget> slivers) =>
    [for (final sliver in slivers) SliverClipRect(key: sliver.key, sliver: sliver)];

/// A header over the top of the list that takes no scroll room, so showing it moves nothing. First in the
/// scroll view: the slivers after it see it as an overlap, as under any pinned header.
class PinnedOverlaySliver extends SingleChildRenderObjectWidget {
  const PinnedOverlaySliver({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPinnedOverlay();
}

class _RenderPinnedOverlay extends RenderSliverSingleBoxAdapter {
  @override
  void performLayout() {
    child!.layout(constraints.asBoxConstraints(), parentUsesSize: true);
    final height = child!.size.height;
    geometry = SliverGeometry(
      paintOrigin: constraints.overlap,
      paintExtent: math.min(height, math.max(0, constraints.remainingPaintExtent - constraints.overlap)),
      layoutExtent: 0,
      maxPaintExtent: height,
      maxScrollObstructionExtent: height,
      hasVisualOverflow: true,
    );
  }

  @override
  double childMainAxisPosition(RenderBox child) => 0;
}
