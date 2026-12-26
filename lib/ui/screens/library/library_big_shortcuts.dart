import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../widgets/focus_ring_button.dart';
import '../../widgets/motion.dart';

/// One of the three big buttons on top of the Library (mockup B): the first item's cover, name and count.
class LibraryBigShortcut {
  const LibraryBigShortcut({
    required this.label,
    required this.count,
    required this.icon,
    this.cover,
    required this.onTap,
  });

  final String label;
  final int count;

  /// Shown in place of the cover when there is nothing to show.
  final IconData icon;
  final Widget Function(double size)? cover;
  final VoidCallback onTap;
}

/// Three columns with the cover on top (phone), three cards with the cover on the left (wide),
/// one per row when the text no longer fits (200 %).
class LibraryBigShortcuts extends StatelessWidget {
  const LibraryBigShortcuts({super.key, required this.items});

  final List<LibraryBigShortcut> items;

  static const _wideCover = 96.0;
  static const _radius = BorderRadius.all(Radius.circular(CcDims.rCard));

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.margin, CcDims.gap8),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / scale;
          // Cover on the left when there is room, also with larger text (a column cover would be huge).
          final wide = box.maxWidth >= 600 && w >= 420;
          final stacked = w < 264;
          if (stacked) {
            return Column(
              children: [
                for (final (i, s) in items.indexed) ...[
                  if (i > 0) const SizedBox(height: CcDims.gap8),
                  _card(context, s, side: true, size: _wideCover),
                ],
              ],
            );
          }
          final gap = wide ? CcDims.gap16 : CcDims.gap8;
          final column = (box.maxWidth - gap * (items.length - 1)) / items.length;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, s) in items.indexed) ...[
                if (i > 0) SizedBox(width: gap),
                Expanded(child: _card(context, s, side: wide, size: wide ? _wideCover : column - 2 * CcDims.gap8)),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _card(BuildContext context, LibraryBigShortcut s, {required bool side, required double size}) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final empty = s.count == 0;
    final art = SizedBox.square(
      dimension: size,
      child: empty || s.cover == null
          ? DecoratedBox(
              decoration: BoxDecoration(color: cc.surface2, borderRadius: BorderRadius.circular(CcDims.rGrid)),
              child: Icon(s.icon, size: 32, color: cc.textMuted),
            )
          : s.cover!(size),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.label, style: empty ? theme.labelLarge?.copyWith(color: cc.textMuted) : theme.labelLarge),
        Text('${s.count}', style: theme.bodySmall?.copyWith(color: cc.textMuted)),
      ],
    );
    return Semantics(
      button: true,
      label: '${s.label}, ${s.count}',
      excludeSemantics: true,
      onTap: s.onTap,
      child: PressScale(
        child: FocusRing(
          radius: _radius,
          child: Material(
            color: cc.surface1,
            borderRadius: _radius,
            child: InkWell(
              borderRadius: _radius,
              onTap: s.onTap,
              child: Padding(
                padding: side
                    ? const EdgeInsets.symmetric(horizontal: CcDims.gap16, vertical: CcDims.gap12)
                    : const EdgeInsets.all(CcDims.gap8),
                child: side
                    ? Row(
                        children: [
                          art,
                          const SizedBox(width: CcDims.gap16),
                          Expanded(child: text),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [art, const SizedBox(height: CcDims.gap6), text],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
