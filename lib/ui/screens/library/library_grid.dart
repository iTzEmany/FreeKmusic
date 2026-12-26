import 'dart:math' as math;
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
    final scaler = MediaQuery.textScalerOf(context);
    final scale = math.max(1.0, scaler.scale(14) / 14);
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    final titleLines = scale >= 1.3 ? 2 : 1;
    double line(TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: 'Ag', style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final textHeight = (titleLines * line(theme.bodyLarge) + line(theme.bodyMedium)).ceilToDouble();
    // S, M, L on a wide screen (M is the size the grid always had); a phone has two columns.
    final cellMax = wide ? const [140.0, 180.0, 240.0][density.clamp(0, 2)] : 220.0;
    SliverGridDelegate delegate(double width) {
      if (wide && scale == 1) {
        return SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: cellMax, childAspectRatio: 0.8);
      }
      // Larger text asks for wider cells, so titles stay readable.
      final columns = math.max(wide ? 1 : 2, (width / (cellMax * scale)).ceil());
      return SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        // A square cover as wide as the column, then the gap and the text.
        mainAxisExtent: width / columns + CcDims.gap6 + textHeight,
      );
    }

    Widget tile(LibraryEntry e) {
      return PressScale(
        child: FocusRing(
          radius: BorderRadius.circular(CcDims.rGrid),
          child: InkWell(
          onTap: () => onOpen(e),
          onLongPress: e.isPlaylist && !isDesktop ? () => onMenu(e, Offset.zero) : null,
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
                  maxLines: titleLines,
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
            sliver: SliverLayoutBuilder(
              builder: (_, c) => SliverGrid.builder(
                gridDelegate: delegate(c.crossAxisExtent),
                itemCount: entries.length,
                itemBuilder: (_, i) => tile(entries[i]),
              ),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
        ],
      ),
    );
  }
}
