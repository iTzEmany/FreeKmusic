import 'package:material_ui/material_ui.dart';

import '../../../core/text/format_utils.dart';
import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';
import '../cover_image.dart';

/// The first albums of a ranking: 2×2, or five in a row where there is room.
class AlbumGrid extends StatelessWidget {
  const AlbumGrid({super.key, required this.items, this.onTap});

  /// How many albums a grid [width] wide shows: the page offers the rest.
  static int shownFor(double width) => width >= CcDims.sheetMaxWidth ? 5 : 4;

  final List<RankedItem> items;

  /// Null, or null for one album = not tappable.
  final VoidCallback? Function(int index)? onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final count = shownFor(box.maxWidth);
      final columns = count == 5 ? 5 : 2;
      final shown = items.take(count).toList();
      return Column(
        children: [
          for (var row = 0; row < shown.length; row += columns)
            Padding(
              padding: EdgeInsets.only(top: row == 0 ? 0 : CcDims.gap12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: CcDims.gap12),
                    Expanded(
                      child: row + c < shown.length
                          ? _Album(row + c + 1, shown[row + c], onTap?.call(row + c))
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _Album extends StatelessWidget {
  const _Album(this.rank, this.item, this.onTap);

  final int rank;
  final RankedItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final name = item.name ?? l.unknownAlbum;
    final artist = item.artist ?? l.unknownArtist;
    final values = playsAndTime(l, item.plays, item.playedMs);
    final lines = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 2 : 1;
    final tile = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (_, box) => CoverImage(coverKey: item.coverKey, size: box.maxWidth, radius: CcDims.rGrid),
        ),
        const SizedBox(height: CcDims.gap6),
        Text(name, maxLines: lines, overflow: TextOverflow.ellipsis, style: theme.bodyLarge),
        Text(artist, maxLines: lines, overflow: TextOverflow.ellipsis, style: theme.bodyMedium),
        Text(values, style: theme.labelMedium?.copyWith(color: context.cc.text)),
      ],
    );
    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      label: ['$rank', name, artist, values].join(', '),
      child: onTap == null
          ? tile
          : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(CcDims.rGrid), child: tile),
    );
  }
}
