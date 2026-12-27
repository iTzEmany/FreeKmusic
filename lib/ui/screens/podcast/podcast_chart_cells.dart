import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/podcast_discover_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/focus_ring_button.dart';
import '../../widgets/net_thumbnail.dart';

/// One place of a chart: [id] is set when the show is followed.
typedef PodcastChartCell = ({PodcastListing item, int rank, int? id, VoidCallback open});

const _gap = CcDims.gap12;
const _bigCover = 120.0;
const _badge = 28.0;

/// The numbered grid: the first place big, then three columns (six on a wide
/// page, two at large text). On a wide page the first takes two columns and two rows.
class PodcastChartCells extends StatelessWidget {
  const PodcastChartCells({super.key, required this.cells});

  final List<PodcastChartCell> cells;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
    sliver: SliverLayoutBuilder(
      builder: (context, box) {
        if (cells.isEmpty) return const SliverToBoxAdapter();
        final large = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
        final wide = box.crossAxisExtent >= CcDims.wideBreakpoint - 2 * CcDims.margin;
        final cols = large ? 2 : (wide ? 6 : 3);
        final beside = wide && !large;
        final head = beside ? cells.skip(1).take(8).toList() : const <PodcastChartCell>[];
        final rest = cells.skip(1 + head.length).toList();
        final rows = (rest.length / cols).ceil();
        return SliverList.builder(
          itemCount: 1 + rows,
          itemBuilder: (context, row) => Padding(
            padding: const EdgeInsets.only(bottom: _gap),
            child: row > 0
                ? _row(rest.skip((row - 1) * cols).take(cols).toList(), cols)
                : beside
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: _gap,
                    children: [
                      Expanded(flex: 2, child: _First(cells.first, stacked: true)),
                      Expanded(
                        flex: 4,
                        child: Column(spacing: _gap, children: [_row(head.take(4).toList(), 4), _row(head.skip(4).toList(), 4)]),
                      ),
                    ],
                  )
                : _First(cells.first, stacked: large),
          ),
        );
      },
    ),
  );

  Widget _row(List<PodcastChartCell> row, int cols) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: _gap,
    children: [
      for (var i = 0; i < cols; i++) Expanded(child: i < row.length ? _Cell(row[i]) : const SizedBox.shrink()),
    ],
  );
}

/// The button of a place, read as «Numero 3, titolo, autore».
class _Place extends StatelessWidget {
  _Place(this.cell, {required this.child}) : super(key: ValueKey('listing-${cell.item.key}'));

  final PodcastChartCell cell;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Semantics(
      container: true,
      button: true,
      label: [
        '${l.tableNumberColumn} ${cell.rank}',
        cell.item.title,
        ?cell.item.author,
        if (cell.id != null) l.podcastSubscribedLabel,
      ].join(', '),
      excludeSemantics: true,
      onTap: cell.open,
      // Its own Material: ink paints on the nearest one, and the page's is not clipped under the header.
      child: Material(
        type: MaterialType.transparency,
        child: FocusRing(
          child: InkWell(onTap: cell.open, borderRadius: BorderRadius.circular(CcDims.rGrid), child: child),
        ),
      ),
    );
  }
}

/// A square cover as wide as its box, with the «followed» tick.
class _Cover extends StatelessWidget {
  const _Cover(this.cell, {this.number = false});

  final PodcastChartCell cell;
  final bool number;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          NetThumbnail(
            url: cell.item.artworkUrl,
            width: box.maxWidth,
            height: box.maxWidth,
            icon: Icons.podcasts_rounded,
            radius: CcDims.rGrid,
          ),
          if (number)
            PositionedDirectional(
              start: CcDims.gap6,
              bottom: CcDims.gap6,
              child: Container(
                constraints: const BoxConstraints(minWidth: _badge, minHeight: _badge),
                padding: const EdgeInsets.symmetric(horizontal: CcDims.gap6),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: cc.bg, borderRadius: BorderRadius.circular(CcDims.rGrid)),
                child: Text('${cell.rank}', style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ),
          if (cell.id != null)
            PositionedDirectional(
              end: CcDims.gap6,
              top: CcDims.gap6,
              child: CircleAvatar(
                radius: _badge / 2,
                backgroundColor: cc.accent,
                child: Icon(Icons.check_rounded, size: CcDims.gap16, color: cc.onAccent),
              ),
            ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.cell);

  final PodcastChartCell cell;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return _Place(
      cell,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Cover(cell, number: true),
          const SizedBox(height: CcDims.gap6),
          Text(cell.item.title, style: theme.titleSmall),
          if (cell.item.author != null) Text(cell.item.author!, style: theme.bodySmall?.copyWith(color: context.cc.textMuted)),
        ],
      ),
    );
  }
}

/// The first place: cover beside the text, or above it ([stacked]).
class _First extends StatelessWidget {
  const _First(this.cell, {required this.stacked});

  final PodcastChartCell cell;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    final cover = _Cover(cell);
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${cell.rank}', style: theme.displaySmall?.copyWith(color: cc.accent, fontWeight: FontWeight.w800)),
        Text(cell.item.title, style: theme.titleMedium),
        if (cell.item.author != null) Text(cell.item.author!, style: theme.bodySmall?.copyWith(color: cc.textMuted)),
      ],
    );
    return _Place(
      cell,
      child: Ink(
        padding: const EdgeInsets.all(CcDims.gap12),
        decoration: BoxDecoration(color: cc.surface2, borderRadius: BorderRadius.circular(CcDims.rCard)),
        child: stacked
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [cover, const SizedBox(height: CcDims.gap8), text])
            : Row(
                spacing: CcDims.gap12,
                children: [SizedBox(width: _bigCover, child: cover), Expanded(child: text)],
              ),
      ),
    );
  }
}
