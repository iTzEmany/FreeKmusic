import 'package:material_ui/material_ui.dart';
import '../../../data/repositories/library_entries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../core/platform.dart' show isDesktop;
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/focus_ring_button.dart';
import '../../widgets/alpha_scroller.dart';
import 'library_entry_parts.dart';

class LibraryList extends StatelessWidget {
  const LibraryList({
    super.key,
    required this.header,
    required this.topInset,
    required this.entries,
    required this.onOpen,
    required this.onMenu,
    required this.showLetters,
  });

  final Widget? header;
  final double topInset;
  final List<LibraryEntry> entries;
  final void Function(LibraryEntry) onOpen;
  final void Function(LibraryEntry, Offset) onMenu;
  final bool showLetters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    // Entries, with a letter (String) before each change of initial in A-Z.
    final rows = <Object>[];
    String? last;
    for (final e in entries) {
      if (showLetters) {
        final letter = leadingLetter(e.title);
        if (letter != last) rows.add(letter);
        last = letter;
      }
      rows.add(e);
    }
    Widget entryRow(LibraryEntry e) => FocusRing(
      child: InkWell(
      onTap: () => onOpen(e),
      onLongPress: e.kind == LibraryKind.playlist && !isDesktop ? () => onMenu(e, Offset.zero) : null,
      onSecondaryTapDown: (d) => onMenu(e, d.globalPosition),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          // «Quaderno» hairline from the text on.
          Positioned(
            left: CcDims.margin + 48 + 12,
            right: CcDims.margin,
            bottom: 0,
            height: 1,
            child: ColoredBox(color: cc.separator),
          ),
          Row(
            children: [
              const SizedBox(width: CcDims.margin),
              LibraryEntryCover(e),
              const SizedBox(width: CcDims.gap12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
              if (e.kind == LibraryKind.playlist && !isDesktop)
                IconButton(
                  tooltip: context.l10n.moreActions,
                  icon: const Icon(Icons.more_vert),
                  onPressed: () => onMenu(e, Offset.zero),
                )
              else
                const SizedBox(width: CcDims.margin),
            ],
          ),
        ],
      ),
      ),
    );
    // Letter rows make the extent vary: the strip goes by position.
    return PositionScroller(
      itemCount: showLetters ? entries.length : 0,
      topInset: () => topInset,
      builder: (controller) => CustomScrollView(
        controller: controller,
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: topInset)),
          if (header != null) SliverToBoxAdapter(child: header),
          SliverVariedExtentList.builder(
            itemCount: rows.length,
            itemExtentBuilder: (i, _) => rows[i] is String
                ? 40 * textScale
                : trackRowExtentOf(context, false),
            itemBuilder: (_, i) {
              final r = rows[i];
              if (r is LibraryEntry) return entryRow(r);
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  CcDims.margin,
                  CcDims.gap16,
                  CcDims.margin,
                  CcDims.gap4,
                ),
                child: Text(
                  r as String,
                  style: theme.titleSmall?.copyWith(color: cc.accentSoft),
                ),
              );
            },
          ),
          SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
        ],
      ),
    );
  }
}
