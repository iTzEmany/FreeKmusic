import 'package:material_ui/material_ui.dart';
import '../../../data/repositories/library_entries.dart';
import '../../../core/platform.dart' show isDesktop;
import '../../theme/tokens.dart';
import '../../widgets/alpha_scroller.dart';
import '../../widgets/focus_ring_button.dart';
import '../../widgets/motion.dart';
import 'library_entry_parts.dart';

class LibraryGrid extends StatelessWidget {
  const LibraryGrid({
    super.key,
    required this.header,
    required this.topInset,
    required this.entries,
    required this.onOpen,
    required this.onMenu,
    required this.density,
    required this.alphabetical,
  });

  final Widget? header;
  final double topInset;
  final List<LibraryEntry> entries;
  final void Function(LibraryEntry) onOpen;
  final void Function(LibraryEntry, Offset) onMenu;
  final int density;

  /// The scroll strip shows only then.
  final bool alphabetical;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    Widget tile(LibraryEntry e) {
      return PressScale(
        child: FocusRing(
          radius: BorderRadius.circular(CcDims.rGrid),
          child: InkWell(
          onTap: () => onOpen(e),
          onLongPress: e.kind == LibraryKind.playlist && !isDesktop ? () => onMenu(e, Offset.zero) : null,
          onSecondaryTapDown: (d) => onMenu(e, d.globalPosition),
          borderRadius: BorderRadius.circular(CcDims.rGrid),
          child: Padding(
            padding: const EdgeInsets.all(CcDims.gap6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, c) =>
                        Center(child: libraryEntryCover(e, c.biggest.shortestSide)),
                  ),
                ),
                const SizedBox(height: CcDims.gap6),
                Text(
                  libraryEntryTitle(context, e),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyLarge,
                ),
                Text(
                  libraryEntrySubtitle(context, e),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        ),
      );
    }

    return PositionScroller(
      itemCount: alphabetical ? entries.length : 0,
      topInset: () => topInset,
      builder: (controller) => CustomScrollView(
        controller: controller,
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: topInset)),
          if (header != null) SliverToBoxAdapter(child: header),
          SliverPadding(
            padding: const EdgeInsets.all(CcDims.margin - CcDims.gap6),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                // S, M, L; M is the size the grid always had.
                maxCrossAxisExtent: const [
                  140.0,
                  180.0,
                  240.0,
                ][density.clamp(0, 2)],
                childAspectRatio: 0.8,
              ),
              itemCount: entries.length,
              itemBuilder: (_, i) => tile(entries[i]),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
        ],
      ),
    );
  }
}
