import 'package:material_ui/material_ui.dart';

import '../../../core/text/format_utils.dart';
import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';
import '../artist_avatar.dart';

/// The first artist of the period, with a large picture. [small] is the Home one:
/// lower, without rank or time.
class ArtistHero extends StatelessWidget {
  const ArtistHero({
    super.key,
    required this.item,
    required this.year,
    this.small = false,
    this.height,
    this.onTap,
  });

  final RankedItem item;
  final bool year, small;

  /// Minimum height (grows with large text); null = the size's own.
  final double? height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final name = item.name ?? l.unknownArtist;
    final title = year ? l.statsArtistOfYear : l.statsArtistOfMonth;
    final values = small ? l.statsPlays(item.plays) : playsAndTime(l, item.plays, item.playedMs);
    final ink = CcOnPicture.text;
    final scrim = small ? CcOnPicture.scrimLight : CcOnPicture.scrim;
    final stack = ConstrainedBox(
      constraints: BoxConstraints(
        // The small one grows with the text, so the picture above it stays.
        minHeight: height ?? (small ? MediaQuery.textScalerOf(context).scale(CcDims.heroHeightSmall) : CcDims.heroHeight),
        minWidth: double.infinity,
      ),
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          Positioned.fill(child: _Picture(item, alignY: small ? -0.15 : -0.64)),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The badge has its own ground: it sits on the fade, so more
              // picture shows; name and values sit on the flat scrim.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [scrim.withValues(alpha: 0), scrim],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(CcDims.gap16, small ? CcDims.gap8 : CcDims.gap48, CcDims.gap16, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(CcDims.rPill)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: CcDims.gap2),
                        child: Text(
                          small ? title : '1, $title',
                          style: theme.labelMedium?.copyWith(color: CcOnPicture.onText),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ColoredBox(
                color: scrim,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(CcDims.gap16, 0, CcDims.gap16, CcDims.gap12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: CcDims.gap4),
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: (small ? theme.titleMedium : theme.titleLarge)?.copyWith(color: ink),
                      ),
                      Text(values, style: theme.bodyMedium?.copyWith(color: ink)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    final card = ClipRRect(borderRadius: BorderRadius.circular(CcDims.rCard), child: stack);
    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      label: [if (!small) '1', name, title, values].join(', '),
      child: onTap == null
          ? card
          // The ink goes over the picture, which would hide it underneath.
          : Stack(
              children: [
                card,
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(CcDims.rCard)),
                  ),
                ),
              ],
            ),
    );
  }
}

/// The photo, or the cover, or large initials on the artist's tint; fills its box.
class _Picture extends StatelessWidget {
  const _Picture(this.item, {required this.alignY});

  final RankedItem item;
  final double alignY;

  @override
  Widget build(BuildContext context) {
    final (back, text) = artistTint(context, item.name);
    final initials = ColoredBox(
      color: back,
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap16),
          child: Text(
            artistMonogram(item.name),
            textScaler: TextScaler.noScaling,
            style: Theme.of(context).textTheme.titleLarge!.sized(CcDims.rankImageLead).copyWith(color: text),
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (_, box) => ArtistPicture(
        artistKey: item.key,
        coverKey: item.coverKey,
        size: box.maxWidth,
        height: box.maxHeight,
        // Faces sit in the upper part of a portrait; in the low Home card a
        // higher crop would leave them under the name.
        alignment: Alignment(0, alignY),
        fallback: SizedBox.expand(child: initials),
      ),
    );
  }
}
