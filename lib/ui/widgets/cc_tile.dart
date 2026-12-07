import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'focus_ring_button.dart';

/// A tappable card: `surface1` (or [color]) with the card radius, ripple and
/// one button node for screen readers that reads [semanticsLabel]. Without
/// [onTap] it is a plain card: its own buttons stay reachable for screen readers.
class CcTile extends StatelessWidget {
  const CcTile({
    super.key,
    required this.child,
    this.onTap,
    this.semanticsLabel,
    this.color,
    this.minHeight = 0,
    this.selected,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticsLabel;
  final Color? color;
  final double minHeight;

  /// Null when the tile is not part of a choice.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(CcDims.rCard);
    final card = FocusRing(
      radius: radius,
      child: Material(
        color: color ?? context.cc.surface1,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: child,
          ),
        ),
      ),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: card,
    );
  }
}
