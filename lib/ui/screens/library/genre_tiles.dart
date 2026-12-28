import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/genre_pick_repository.dart' show GenreCount;
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_tile.dart';
import '../../widgets/genre_sign.dart';

/// One tile of Libreria › Generi: [styles] are the main ones by name; [openStyle] is the style a search found.
typedef GenreTileData = ({GenreCount genre, String name, List<String> styles, String? openStyle});

/// Sign, name, count and main styles, on the surface of the Search tiles (270).
class GenreTile extends StatelessWidget {
  const GenreTile(this.data, {super.key, this.selected, required this.onTap});

  final GenreTileData data;
  final bool? selected;
  final VoidCallback onTap;

  static const _sign = 32.0, _minHeight = 116.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final count = l.tracksCount(data.genre.count);
    final styles = data.styles.join(', ');
    return CcTile(
      key: ValueKey('genre-${data.genre.id}'),
      semanticsLabel: [data.name, count, if (styles.isNotEmpty) styles].join(', '),
      selected: selected,
      color: (selected ?? false) ? cc.surface3 : null,
      minHeight: _minHeight,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GenreSignView(bigGenreSign(data.genre.id), size: _sign, color: cc.accentSoft),
            const SizedBox(height: CcDims.gap6),
            Text(data.name, style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            Text(count, style: theme.labelMedium),
            if (styles.isNotEmpty) Text(styles, style: theme.bodySmall?.copyWith(color: cc.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// The tiles [columns] wide; the tiles of a row are as tall as the tallest, so large text is never cut.
class GenreTileGrid extends StatelessWidget {
  const GenreTileGrid({super.key, required this.tiles, required this.columns, required this.tileOf});

  final List<GenreTileData> tiles;
  final int columns;
  final Widget Function(GenreTileData) tileOf;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, 0),
    sliver: SliverList.builder(
      itemCount: (tiles.length / columns).ceil(),
      itemBuilder: (_, row) => Padding(
        padding: const EdgeInsets.only(bottom: CcDims.gap8),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CcDims.gap8,
            children: [
              for (var i = row * columns; i < (row + 1) * columns; i++)
                Expanded(child: i < tiles.length ? tileOf(tiles[i]) : const SizedBox.shrink()),
            ],
          ),
        ),
      ),
    ),
  );
}

/// «Sto cercando generi più precisi, N di M», while a search runs.
class GenreProgressCard extends StatelessWidget {
  const GenreProgressCard({super.key, required this.done, required this.total});

  final int done, total;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final title = l.genreProgress(done, total);
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
      child: Semantics(
        container: true,
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(CcDims.gap12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: theme.titleSmall),
                Text(l.genreProgressHelp, style: theme.bodySmall?.copyWith(color: context.cc.textMuted)),
                const SizedBox(height: CcDims.gap8),
                LinearProgressIndicator(value: total == 0 ? 0 : done / total, semanticsLabel: title),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
