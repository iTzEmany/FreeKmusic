import 'package:material_ui/material_ui.dart';

import '../../../core/text/format_utils.dart';
import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';
import '../artist_avatar.dart';
import '../cover_image.dart';

/// [m] on the statistics, [s] in the Home Highlights: no time and no bar.
enum RankingSize { m, s }

/// What a ranking entry says under its name: its artist, or how many tracks of the artist.
String _subtitle(BuildContext context, RankedItem item, bool isArtist) {
  final l = context.l10n;
  if (isArtist) return l.statsDistinct(item.distinctTracks ?? 0);
  return item.artist ?? l.unknownArtist;
}

/// One line of a ranking; one node for the screen reader. Without [onTap] it is
/// not a button and draws no ink.
class RankingRow extends StatelessWidget {
  const RankingRow({
    super.key,
    required this.rank,
    required this.item,
    this.isArtist = false,
    this.size = RankingSize.m,
    this.lead = false,
    this.max,
    this.onTap,
  });

  final int rank;
  final RankedItem item;
  final bool isArtist;
  final RankingSize size;

  /// The larger first row.
  final bool lead;

  /// Plays of the first of the ranking, for the bar; null = no bar.
  final int? max;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    final small = size == RankingSize.s;
    final name = item.name ?? (isArtist ? l.unknownArtist : l.unknownAlbum);
    final subtitle = _subtitle(context, item, isArtist);
    final plays = l.statsPlays(item.plays);
    final time = small ? null : formatListened(l, item.playedMs);
    // Large text: the values go under the name, or nothing is left for it.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final imageSize = small
        ? CcDims.rankImageSmall
        : lead
        ? CcDims.rankImageLead
        : CcDims.rankImage;
    final muted = theme.bodyMedium;
    final strong = theme.titleSmall;
    final row = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: lead
            ? CcDims.rankRowLead
            : small
            ? CcDims.rankRowSmall
            : CcDims.rankRow,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: CcDims.gap6),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: CcDims.rankNumber),
              child: Text(
                '$rank',
                textAlign: TextAlign.center,
                style: strong?.copyWith(color: cc.textMuted),
              ),
            ),
            const SizedBox(width: CcDims.gap12),
            isArtist
                ? ArtistAvatar(
                    name: item.name,
                    size: imageSize,
                    coverKey: item.coverKey,
                    artistKey: item.key,
                    downloadedPhoto: true,
                  )
                : CoverImage(coverKey: item.coverKey, size: imageSize),
            const SizedBox(width: CcDims.gap12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: stacked ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: lead ? theme.titleMedium : theme.bodyLarge,
                  ),
                  Text(subtitle, maxLines: stacked ? 2 : 1, overflow: TextOverflow.ellipsis, style: muted),
                  if (stacked) Text(time == null ? plays : '$plays, $time', style: strong),
                  if (!small && max != null)
                    Padding(
                      padding: const EdgeInsets.only(top: CcDims.gap6),
                      child: _Bar(max! <= 0 ? 0 : (item.plays / max!).clamp(0, 1)),
                    ),
                ],
              ),
            ),
            if (!stacked) ...[
              const SizedBox(width: CcDims.gap12),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: CcDims.rankValues),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: small
                      // «18» over «ascolti»: the plural without its number, in every language.
                      ? [
                          Text('${item.plays}', style: strong),
                          Text(plays.replaceFirst('${item.plays}', '').trim(), style: muted),
                        ]
                      : [Text(plays, style: strong), Text(time!, style: muted)],
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      label: ['$rank', name, subtitle, plays, ?time].join(', '),
      child: onTap == null
          ? row
          : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(CcDims.rGrid), child: row),
    );
  }
}

/// The share of the first of the ranking.
class _Bar extends StatelessWidget {
  const _Bar(this.share);

  final num share;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(CcDims.rBar),
    child: ColoredBox(
      color: context.cc.surface3,
      child: SizedBox(
        height: CcDims.rankBar,
        width: double.infinity,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: share.toDouble(),
          child: ColoredBox(color: context.cc.accent),
        ),
      ),
    ),
  );
}
