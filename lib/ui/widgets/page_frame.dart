import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// The one frame of every desktop page (D-720): from [CcDims.wideBreakpoint] up
/// it is at most [maxWidth] wide and centered (the pages keep their own side
/// margins); below it returns [child] as is.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.child}) : _list = false, heightFactor = null;

  /// A list page: at most [CcDims.listWidth] wide and centred at the top.
  /// [heightFactor] 1 for a bar that must stay as tall as its content.
  const PageFrame.list({super.key, required this.child, this.heightFactor}) : _list = true;

  static const maxWidth = 1136.0;

  final Widget child;
  final bool _list;
  final double? heightFactor;

  /// The side space a frame of [contentWidth] leaves in [width]: what a header above a framed body
  /// takes to line up with it. [maxWidth] is the grid frame, any other width a centred column.
  static double inset(double width, double contentWidth) {
    if (contentWidth != maxWidth) return width > contentWidth ? (width - contentWidth) / 2 : 0;
    if (width < CcDims.wideBreakpoint) return 0;
    return (width > maxWidth ? (width - maxWidth) / 2 : 0) + (width >= maxWidth + 2 * CcDims.gap16 ? CcDims.gap16 : 0);
  }

  @override
  Widget build(BuildContext context) => _list ? _listFrame() : _gridFrame();

  Widget _listFrame() => Align(
    alignment: Alignment.topCenter,
    heightFactor: heightFactor,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: CcDims.listWidth),
      child: child,
    ),
  );

  Widget _gridFrame() => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth < CcDims.wideBreakpoint) return child;
      // The pages keep their own 16 px: from maxWidth + 2 * 16 the frame adds
      // another 16, so the real margin is 32 (D-720).
      final framed = box.maxWidth >= maxWidth + 2 * CcDims.gap16
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.gap16),
              child: child,
            )
          : child;
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: framed,
        ),
      );
    },
  );
}
