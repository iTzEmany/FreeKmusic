import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../widgets/focus_ring_button.dart';
import '../../widgets/motion.dart';

class LibraryShortcut {
  const LibraryShortcut({
    required this.label,
    this.icon,
    this.meta,
    this.dim = false,
    required this.onTap,
  });

  final String label;

  /// Home and Libreria have none (mockup); Memoria tools keep theirs.
  final IconData? icon;

  /// The second line under the label, count with its unit («87 brani»).
  final String? meta;
  final VoidCallback onTap;

  /// Nothing in it yet: icon and label muted.
  final bool dim;
}

/// Grid of equal-width blocks. Blocks without an icon (Home, Libreria): up to 3 on one row, else
/// 2 columns; from 720 dp more than 3 become chips as wide as their text that wrap. Blocks with an
/// icon (Memoria, and Libreria with [library]): one column per 160 dp, up to 4.
class LibraryShortcuts extends StatelessWidget {
  const LibraryShortcuts({super.key, required this.items, this.library = false});

  final List<LibraryShortcut> items;

  /// The Library's compact buttons (mockup B): taller, accent icon, text never cut.
  final bool library;

  static const _gap = 8.0;
  static const _radius = BorderRadius.all(Radius.circular(CcDims.rCard));

  Widget _block(BuildContext context, LibraryShortcut s, {bool wrap = false}) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: [s.label, ?s.meta].join(', '),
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
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: library ? 64 : 56),
              child: Padding(
                // 6 dp like the mockup, so nine labels fit one row at 1280 px.
                padding: s.icon == null
                    ? EdgeInsets.symmetric(horizontal: wrap ? CcDims.gap10 : CcDims.gap6, vertical: CcDims.gap4)
                    : const EdgeInsets.symmetric(
                        horizontal: CcDims.gap12,
                        vertical: CcDims.gap10,
                      ),
                child: s.icon == null
                    ? Column(
                        mainAxisSize: wrap ? MainAxisSize.min : MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.label,
                            // Wide chips are as wide as their text, never cut (F-108).
                            maxLines: wrap ? null : 1,
                            overflow: wrap ? null : TextOverflow.ellipsis,
                            style: theme.labelLarge,
                          ),
                          if (s.meta != null)
                            Text(
                              s.meta!,
                              maxLines: wrap ? null : 1,
                              overflow: wrap ? null : TextOverflow.ellipsis,
                              style: theme.bodySmall?.copyWith(
                                color: cc.textMuted,
                              ),
                            ),
                        ],
                      )
                    : Row(
                        children: [
                          Icon(s.icon, size: 22, color: library && !s.dim ? cc.accentSoft : cc.textMuted),
                          const SizedBox(width: CcDims.gap12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.label,
                                  maxLines: library ? null : 2,
                                  overflow: library ? null : TextOverflow.ellipsis,
                                  style: s.dim ? theme.labelLarge?.copyWith(color: cc.textMuted) : theme.labelLarge,
                                ),
                                if (s.meta != null)
                                  Text(
                                    s.meta!,
                                    maxLines: library ? null : 1,
                                    overflow: library ? null : TextOverflow.ellipsis,
                                    style: theme.bodySmall?.copyWith(
                                      color: cc.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = items;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final gap = !library
        ? _gap
        : MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint
        ? CcDims.gap16
        : CcDims.gap12;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap8,
        CcDims.margin,
        CcDims.gap8,
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth / scale;
          // Iconless: wide = every block on one row; phone = 2 columns, an odd
          // last one takes the whole row (D-28, D-53). Icons: as before 43.
          final iconic = visible.any((s) => s.icon != null);
          if (!iconic && w >= 720 && visible.length > 3) {
            return Wrap(
              spacing: _gap,
              runSpacing: _gap,
              children: [for (final s in visible) _block(context, s, wrap: true)],
            );
          }
          final cols = iconic
              ? (w ~/ 160).clamp(1, 4)
              : (visible.length <= 3 ? visible.length : 2);
          return Column(
            children: [
              for (var i = 0; i < visible.length; i += cols) ...[
                if (i > 0) SizedBox(height: gap),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (
                        var j = i;
                        j < i + cols && (iconic || j < visible.length);
                        j++
                      ) ...[
                        if (j > i) SizedBox(width: gap),
                        Expanded(
                          child: j < visible.length
                              ? _block(context, visible[j])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
