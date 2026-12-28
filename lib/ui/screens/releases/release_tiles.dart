import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/release_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/clock_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/album_grid.dart' show albumGridColumns;
import '../../widgets/focus_ring_button.dart';
import '../../widgets/net_thumbnail.dart';
import '../../widgets/shelf_scroller.dart';
import '../online/artist_page_sections.dart' show thumbAt;
import 'release_labels.dart';

String _foundLabel(BuildContext context, WidgetRef ref, RecentRelease r) => releaseFoundLabel(
    context.l10n, Localizations.localeOf(context).toLanguageTag(), r.release.firstSeenAt,
    ref.watch(clockProvider)());

/// «Artista, album» and, with [found], when it was found; then the variants.
String _meta(BuildContext context, WidgetRef ref, RecentRelease r, {bool found = false}) {
  final l = context.l10n;
  return [
    r.artistName,
    releaseKindInline(l, r.release),
    if (found) _foundLabel(context, ref, r),
    if (r.variants > 0) l.releaseVariants(r.variants),
  ].join(', ');
}

/// Text that never breaks inside a word: the first word wider than the box is
/// cut with an ellipsis on its own line, and the text stops there.
class WholeWordsText extends StatelessWidget {
  const WholeWordsText(this.text, {super.key, required this.maxLines, this.style, this.textAlign});

  final String text;
  final int maxLines;
  final TextStyle? style;
  final TextAlign? textAlign;

  String _fit(String text, double width, TextPainter painter, TextStyle style) {
    bool fits(String word) {
      painter
        ..text = TextSpan(text: word, style: style)
        ..layout();
      return painter.width <= width;
    }

    final words = text.split(' ');
    final wide = words.indexWhere((word) => !fits(word));
    if (wide < 0) return text;
    var cut = words[wide].characters;
    while (cut.isNotEmpty && !fits('$cut\u2026')) {
      cut = cut.skipLast(1);
    }
    return [...words.take(wide), '$cut\u2026'].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(textDirection: direction, textScaler: scaler);
        final shown = _fit(text, box.maxWidth, painter, effective);
        painter.dispose();
        return Text(
          shown,
          semanticsLabel: text,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: style,
        );
      },
    );
  }
}

/// Round artist photos as the filter, «Tutti» first.
class ArtistFilterRow extends StatelessWidget {
  const ArtistFilterRow({
    super.key,
    required this.artists,
    required this.photos,
    required this.selected,
    required this.onSelected,
  });

  static const photo = 64.0, _ring = 3.0, _item = 96.0;

  /// Artist id to name, in the order shown; and to photo address.
  final Map<String, String> artists;
  final Map<String, String?> photos;

  /// Null: all.
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final width = _item * scaler.scale(1).clamp(1.0, 1.5);
    final entries = artists.entries.toList();
    return SizedBox(
      // Photo and ring, gap, two lines of name.
      height: photo + 2 * _ring + CcDims.gap6 + 2 * scaler.scale(14) * 1.5 + 2 * CcDims.gap8,
      child: ShelfScroller(
        builder: (_, controller) => ListView.separated(
          controller: controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
          itemCount: entries.length + 1,
          separatorBuilder: (_, _) => const SizedBox(width: CcDims.gap12),
          itemBuilder: (context, i) {
            final e = i == 0 ? null : entries[i - 1];
            return _avatar(context, width, e?.key, e?.value ?? context.l10n.releasesAllArtists);
          },
        ),
      ),
    );
  }

  Widget _avatar(BuildContext context, double width, String? id, String name) {
    final cc = context.cc;
    final on = selected == id;
    void tap() => onSelected(on ? null : id);
    return Semantics(
      key: ValueKey('release-artist-${id ?? 'all'}'),
      button: true,
      selected: on,
      label: name,
      excludeSemantics: true,
      onTap: tap,
      child: FocusRing(
        child: InkWell(
          onTap: tap,
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: on ? cc.accent : Colors.transparent, width: _ring),
                  ),
                  child: id == null
                      ? CircleAvatar(
                          radius: photo / 2,
                          backgroundColor: cc.surface2,
                          child: Icon(Icons.album_rounded, color: cc.accentSoft),
                        )
                      : NetThumbnail(
                          url: thumbAt(context, photos[id], photo),
                          width: photo,
                          height: photo,
                          icon: Icons.person_rounded,
                          circle: true,
                        ),
                ),
                const SizedBox(height: CcDims.gap6),
                WholeWordsText(
                  name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cc.text,
                    fontWeight: on ? FontWeight.w700 : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The newest new release, large: cover above on a phone, at the left on a
/// wide page.
class ReleaseHero extends ConsumerWidget {
  const ReleaseHero({super.key, required this.release});

  /// From this width the text goes beside a cover of [sideCover].
  static const sideBySideFrom = 600.0, sideCover = 320.0;

  final RecentRelease release;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap8),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: FocusRing(
            radius: BorderRadius.circular(CcDims.rCard),
            child: InkWell(
              onTap: () => openRelease(context, ref, release),
              child: LayoutBuilder(
                builder: (context, box) => box.maxWidth < sideBySideFrom
                    ? _stacked(context, ref, box.maxWidth)
                    : _sideBySide(context, ref),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cover(BuildContext context, double width) => NetThumbnail(
    url: thumbAt(context, release.release.thumbUrl, width),
    width: width,
    height: width / 1.25,
    radius: CcDims.rCard,
    icon: Icons.album_rounded,
  );

  Widget _title(BuildContext context) => Text(
    release.release.title,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: Theme.of(context).textTheme.titleLarge,
  );

  Widget _stacked(BuildContext context, WidgetRef ref, double width) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _cover(context, width),
      const SizedBox(height: CcDims.gap8),
      _title(context),
      Text(_meta(context, ref, release, found: true), style: Theme.of(context).textTheme.bodyMedium),
    ],
  );

  Widget _sideBySide(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final more = release.variants > 0 ? ', ${l.releaseVariants(release.variants)}' : '';
    return Row(
      children: [
        _cover(context, sideCover),
        const SizedBox(width: CcDims.gap16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _title(context),
              const SizedBox(height: CcDims.gap4),
              Text('${release.artistName}$more', style: theme.bodyLarge),
              Text(
                '${releaseKindName(l, release.release)}, ${_foundLabel(context, ref, release)}',
                style: theme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// «Da ascoltare»: the album-grid look with pictures from the network.
class ReleaseGrid extends StatelessWidget {
  const ReleaseGrid({super.key, required this.releases});

  final List<RecentRelease> releases;

  /// The cell's padding is inside the page margin, so the covers line up with it.
  static const _side = CcDims.margin - CcDims.gap6;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final large = scaler.scale(1) >= 1.5;
    final titleLines = large ? 2 : 1;
    // Padding, gap and the lines of title and «artist, kind».
    final below = 3 * CcDims.gap6 +
        titleLines * scaler.scale(15) * 1.5 + (large ? 3 : 2) * scaler.scale(12) * 1.5;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: _side),
      sliver: SliverLayoutBuilder(
        builder: (context, box) {
          final columns = albumGridColumns(box.crossAxisExtent + 2 * _side);
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              // Cover (the cell less its padding) plus [below].
              mainAxisExtent: box.crossAxisExtent / columns + below,
            ),
            itemCount: releases.length,
            itemBuilder: (_, i) => _ReleaseCell(releases[i], titleLines: titleLines),
          );
        },
      ),
    );
  }
}

class _ReleaseCell extends ConsumerWidget {
  const _ReleaseCell(this.release, {required this.titleLines});

  final RecentRelease release;
  final int titleLines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    final r = release.release;
    return MergeSemantics(
      key: ValueKey('release-cell-${r.browseId}'),
      child: Semantics(
        button: true,
        child: FocusRing(
          radius: BorderRadius.circular(CcDims.rGrid),
          child: InkWell(
            borderRadius: BorderRadius.circular(CcDims.rGrid),
            onTap: () => openRelease(context, ref, release),
            child: Padding(
              padding: const EdgeInsets.all(CcDims.gap6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: LayoutBuilder(
                      builder: (context, c) => NetThumbnail(
                        url: thumbAt(context, r.thumbUrl, c.maxWidth),
                        width: c.maxWidth,
                        height: c.maxWidth,
                        radius: CcDims.rGrid,
                        icon: Icons.album_rounded,
                      ),
                    ),
                  ),
                  const SizedBox(height: CcDims.gap6),
                  WholeWordsText(r.title, maxLines: titleLines, style: theme.bodyLarge),
                  WholeWordsText(_meta(context, ref, release),
                      maxLines: titleLines + 1, style: theme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «Già viste»: a row with the date it was found.
class ReleaseRow extends ConsumerWidget {
  const ReleaseRow({super.key, required this.release});

  final RecentRelease release;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = release.release;
    return ListTile(
      key: ValueKey('release-row-${r.browseId}'),
      leading: NetThumbnail(
        url: thumbAt(context, r.thumbUrl, CcDims.rowCover),
        width: CcDims.rowCover,
        height: CcDims.rowCover,
        icon: Icons.album_rounded,
      ),
      title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(_meta(context, ref, release, found: true), maxLines: 3, overflow: TextOverflow.ellipsis),
      onTap: () => openRelease(context, ref, release),
    );
  }
}
