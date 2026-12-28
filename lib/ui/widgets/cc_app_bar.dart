import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// The one app bar. The title is the page title ([ccPageTitle]) on up to two
/// lines; colours and elevation come from the theme.
class CcAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CcAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    this.bottom,
    this.backgroundColor,
    this.titleSpacing,
    this.surfaceTintColor,
    this.compactTitle = false,
    this.implyLeading = true,
  });

  /// Plain text title; use [titleWidget] for anything else.
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Color? backgroundColor;
  final double? titleSpacing;
  final Color? surfaceTintColor;

  /// The theme's smaller title, for the screens whose approved mockup has its
  /// own header (Settings and its pages, Memory, theme editor).
  final bool compactTitle;

  /// False: no back arrow (a page embedded beside its list).
  final bool implyLeading;

  /// AppBar never scales its title past this.
  static const _maxTitleScale = 1.34;

  /// Room for two title lines at [_maxTitleScale]: the Scaffold's upper bound,
  /// the bar itself takes only what the text scale needs.
  static const _tallToolbar = 76.0;

  bool get _twoLines => title != null && titleWidget == null && !compactTitle;

  double get _bottomHeight => bottom?.preferredSize.height ?? 0;

  @override
  Size get preferredSize =>
      Size.fromHeight((_twoLines ? _tallToolbar : kToolbarHeight) + _bottomHeight);

  /// Whether [title] needs the second line next to the back button and the
  /// actions (each reserved generously: better one dp too tall than a cut title).
  bool _wraps(BuildContext context, double width, TextScaler scaler) {
    final free = width - kToolbarHeight * (1 + (actions?.length ?? 0)) - 2 * (titleSpacing ?? CcDims.gap16);
    final painter = TextPainter(
      text: TextSpan(text: title, style: ccPageTitle(context.cc)),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout(maxWidth: math.max(0, free));
    final wraps = painter.didExceedMaxLines;
    painter.dispose();
    return wraps;
  }

  @override
  Widget build(BuildContext context) {
    if (!_twoLines) return _bar(context, kToolbarHeight);
    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _maxTitleScale);
        final line = scaler.scale(CcDims.pageTitle) * ccPageTitle(context.cc).height!;
        final toolbar = _wraps(context, box.maxWidth, scaler)
            ? math.max(kToolbarHeight, 2.0 * line.ceil())
            : kToolbarHeight;
        return SizedBox(
          height: toolbar + _bottomHeight + MediaQuery.paddingOf(context).top,
          child: _bar(context, toolbar),
        );
      },
    );
  }

  Widget _bar(BuildContext context, double toolbar) => AppBar(
    toolbarHeight: toolbar,
    automaticallyImplyLeading: implyLeading,
    title: titleWidget ??
        (title == null
            ? null
            : _twoLines
            ? Text(title!, maxLines: 2, softWrap: true, overflow: TextOverflow.ellipsis)
            : Text(title!)),
    titleTextStyle: compactTitle ? null : ccPageTitle(context.cc),
    actions: actions,
    bottom: bottom,
    backgroundColor: backgroundColor,
    titleSpacing: titleSpacing,
    surfaceTintColor: surfaceTintColor,
  );
}
