import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// The header of a tab (Home, Search, Library): the page title in the same
/// place on each, actions on the right.
class TabHeader extends StatelessWidget {
  const TabHeader(
    this.title, {
    super.key,
    this.beside,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap12, CcDims.gap4, CcDims.gap8),
  });

  final String title;

  /// Sits right after the title (an info button).
  final Widget? beside;
  final List<Widget> actions;

  /// Only for a header inside a surface that already has an inset of its own.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final style = ccPageTitle(context.cc);
    // A single word is scaled down rather than broken in the middle.
    final text = title.contains(' ')
        ? Text(title, style: style)
        : FittedBox(fit: BoxFit.scaleDown, child: Text(title, maxLines: 1, style: style));
    return Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: CcDims.gap48),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(child: Semantics(header: true, child: text)),
                  ?beside,
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}
