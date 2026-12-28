import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../core/online/google_thumb.dart';
import '../../../core/online/ytm_artist.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/tokens.dart';
import '../../widgets/album_card.dart' show CoverCard;
import '../../widgets/album_grid.dart' show albumGridColumns, coverGridDelegate;
import '../../widgets/collection_header.dart';
import '../../widgets/play_buttons.dart' show PlayCircleButton;
import '../../widgets/dislike_sheet.dart' show BlockedArtistMark, isArtistBlocked;
import '../../widgets/motion.dart';
import '../../widgets/net_thumbnail.dart';
import '../../widgets/section_header.dart';
import '../../widgets/shuffle_button.dart' show ShufflePill;
import '../../widgets/skeleton.dart';

/// A picture of [url] at [size] dp, asked of Google at the right step.
String? thumbAt(BuildContext context, String? url, double size) => url == null
    ? null
    : googleThumbAt(
        url,
        (size * MediaQuery.devicePixelRatioOf(context)).round(),
      );

/// Photo, name and monthly audience at the top of an artist page. Built from
/// the reference the page was opened from, so it is there while the page loads.
class ArtistHeader extends ConsumerWidget {
  const ArtistHeader({
    super.key,
    required this.artist,
    this.audience,
    this.actions = const [],
  });

  final YtmArtistRef artist;

  /// «25.9M monthly audience» once the page is read.
  final String? audience;

  /// Play, Shuffle, «Segui» and ⋮.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = audience ?? artist.audience;
    return CollectionHeader(
      cover: (s) => NetThumbnail(
        url: thumbAt(context, artist.thumbnailUrl, s.round().toDouble()),
        width: s,
        height: s,
        icon: Icons.person_rounded,
        circle: true,
      ),
      name: artist.name,
      meta: text == null || text.isEmpty ? null : text,
      // Only when blocked: an empty child would still take a gap of the Wrap.
      actions: [if (isArtistBlocked(ref, artist.name)) BlockedArtistMark(artist.name, label: true), ...actions],
    );
  }
}

/// Play / Shuffle of every song of the artist (D-430) in the header's actions; Play waits while the
/// list loads or starts, and stays off when there is nothing to play.
class ArtistPlayRow extends StatefulWidget {
  const ArtistPlayRow({
    super.key,
    required this.busy,
    required this.canPlay,
    required this.onPlay,
    required this.listKey,
  });

  final bool busy, canPlay;
  final Future<void> Function() onPlay;

  /// The page's list for the «Casuale» toggle (D-534).
  final Object listKey;

  @override
  State<ArtistPlayRow> createState() => _ArtistPlayRowState();
}

class _ArtistPlayRowState extends State<ArtistPlayRow> {
  bool _starting = false; // playMixed resolves up to 100 ids

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      await widget.onPlay();
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final busy = widget.busy || _starting;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            PlayCircleButton(
              key: const ValueKey('artist-play'),
              tooltip: busy ? l.artistLoadingSongs : null,
              onPressed: !busy && widget.canPlay ? _start : null,
            ),
            if (busy)
              Positioned.fill(
                child: IgnorePointer(
                  child: CircularProgressIndicator(strokeWidth: 2, color: context.cc.text, semanticsLabel: l.playerLoading),
                ),
              ),
          ],
        ),
        const SizedBox(width: CcDims.gap4),
        ShufflePill(key: const ValueKey('artist-shuffle'), listKey: widget.listKey, iconOnly: true),
      ],
    );
  }
}

/// The line under the header while the songs load, or when the top ones are missing.
class ArtistPlayNote extends StatelessWidget {
  const ArtistPlayNote({super.key, required this.busy, required this.topMissing});

  final bool busy, topMissing;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (!busy && !topMissing) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap4),
      child: Semantics(
        liveRegion: true,
        child: Text(
          busy ? l.artistLoadingSongs : l.artistTopMissing,
          key: busy ? null : const ValueKey('artist-top-missing'),
          textAlign: MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint ? TextAlign.start : TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

/// «Non in linea · dati del 21/10/2026» over an old copy of the page.
class OfflineNotice extends StatelessWidget {
  const OfflineNotice({super.key, required this.fetchedAt});

  final DateTime fetchedAt;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final date = MaterialLocalizations.of(context).formatShortDate(fetchedAt);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap4,
        CcDims.margin,
        CcDims.gap4,
      ),
      child: Container(
        key: const ValueKey('offline-notice'),
        padding: const EdgeInsets.symmetric(
          horizontal: CcDims.gap12,
          vertical: CcDims.gap8,
        ),
        decoration: BoxDecoration(
          color: cc.surface1,
          borderRadius: BorderRadius.circular(CcDims.rCard),
        ),
        child: Row(
          children: [
            Icon(Icons.cloud_off_rounded, size: 18, color: cc.textMuted),
            const SizedBox(width: CcDims.gap8),
            Expanded(
              child: Text(
                context.l10n.ytmOffline(date),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder rows where the songs will be, while the page loads.
class PageSkeleton extends StatelessWidget {
  const PageSkeleton({super.key, this.rows = 5});

  final int rows;

  @override
  Widget build(BuildContext context) => Padding(
    key: const ValueKey('page-skeleton'),
    padding: const EdgeInsets.symmetric(vertical: CcDims.gap12),
    child: Skeleton.list(rows: rows),
  );
}

/// A shelf of albums, singles or EPs: a grid of covers, at least [minShown] before «Tutti».
class ReleaseList extends StatelessWidget {
  const ReleaseList({
    super.key,
    required this.shelf,
    required this.onOpen,
    this.onMore,
  });

  final YtmReleaseShelf shelf;
  final void Function(YtmRelease) onOpen;

  /// Null hides «Tutti» (the page gave no link): then every release is shown.
  final VoidCallback? onMore;

  static const minShown = 6;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          shelf.title,
          actionLabel: onMore == null ? null : l.showAll,
          onAction: onMore,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin - CcDims.gap8),
          child: LayoutBuilder(
            builder: (context, c) {
              final all = shelf.releases.length;
              final shown = onMore == null ? all : math.min(all, math.max(minShown, albumGridColumns(c.maxWidth)));
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(CcDims.gap8),
                gridDelegate: coverGridDelegate(c.maxWidth),
                itemCount: shown,
                itemBuilder: (_, i) => ReleaseCard(release: shelf.releases[i], onTap: onOpen),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// «EP • 2025» as «EP, 2025»; empty when the page gave nothing.
String releaseLine(String subtitle) =>
    subtitle.replaceAll(RegExp(r' [\u2022\u00b7] '), ', ');

/// One release as a cover: title and a line like «EP, 2025».
class ReleaseCard extends StatelessWidget {
  const ReleaseCard({super.key, required this.release, required this.onTap});

  final YtmRelease release;
  final void Function(YtmRelease) onTap;

  @override
  Widget build(BuildContext context) => CoverCard(
    key: ValueKey('release-${release.browseId}'),
    title: release.title,
    subtitle: releaseLine(release.subtitle),
    onTap: () => onTap(release),
    cover: (s) => NetThumbnail(url: thumbAt(context, release.thumbnailUrl, s), width: s, height: s, icon: Icons.album_rounded, radius: CcDims.gap8),
  );
}

/// «Fans might also like»: three rows with a round photo.
class ArtistList extends StatelessWidget {
  const ArtistList({super.key, required this.shelf, required this.onOpen});

  final YtmArtistShelf shelf;
  final void Function(YtmArtistRef) onOpen;

  static const maxRows = 3;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(shelf.title),
        for (final a in shelf.artists.take(maxRows))
          PressScale(
            child: InkWell(
              key: ValueKey('similar-${a.id}'),
              onTap: () => onOpen(a),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: CcDims.margin,
                  vertical: CcDims.gap8,
                ),
                child: Row(
                  children: [
                    NetThumbnail(
                      url: thumbAt(context, a.thumbnailUrl, 48),
                      width: CcDims.rowCover,
                      height: CcDims.rowCover,
                      icon: Icons.person_rounded,
                      circle: true,
                    ),
                    const SizedBox(width: CcDims.gap12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  a.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.titleSmall,
                                ),
                              ),
                              BlockedArtistMark(a.name),
                            ],
                          ),
                          if (a.audience != null && a.audience!.isNotEmpty)
                            Text(
                              l.ytmArtistWithAudience(a.audience!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
      ],
    );
  }
}

/// The biography: four lines, «Altro» opens the rest.
class AboutSection extends StatefulWidget {
  const AboutSection({super.key, required this.text});

  final String text;

  @override
  State<AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends State<AboutSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(l.ytmAbout),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
          child: Text(
            widget.text,
            key: const ValueKey('about-text'),
            maxLines: _open ? null : 4,
            overflow: _open ? TextOverflow.visible : TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: cc.textMuted),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CcDims.margin - CcDims.gap8,
          ),
          child: TextButton(
            key: const ValueKey('about-toggle'),
            onPressed: () => setState(() => _open = !_open),
            child: Text(_open ? l.ytmLess : l.ytmMore),
          ),
        ),
      ],
    );
  }
}

/// «2 profili uniti» under the header of a merged page; a tap lists them.
class MergedProfilesNote extends StatelessWidget {
  const MergedProfilesNote({
    super.key,
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Semantics(
      button: true,
      child: InkWell(
        key: const ValueKey('merged-note'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: Text(
                context.l10n.artistMergedNote(count),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.cc.textMuted),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// «Sembra lo stesso artista…»: merge the two profiles or say they are different.
class MergeWarning extends StatelessWidget {
  const MergeWarning({
    super.key,
    required this.other,
    required this.onMerge,
    required this.onDifferent,
  });

  /// What names the other profile («Marco Castello · 38 mila iscritti»).
  final String other;
  final VoidCallback onMerge, onDifferent;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    return Container(
      key: const ValueKey('merge-warning'),
      margin: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap8,
        CcDims.margin,
        0,
      ),
      padding: const EdgeInsets.fromLTRB(
        CcDims.gap12,
        CcDims.gap12,
        CcDims.gap8,
        CcDims.gap4,
      ),
      decoration: BoxDecoration(
        color: cc.surface2,
        borderRadius: BorderRadius.circular(CcDims.rCard),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.artistSameWarn(other),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                children: [
                  TextButton(
                    key: const ValueKey('merge-different'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: onDifferent,
                    child: Text(l.artistNotSame),
                  ),
                  TextButton(
                    key: const ValueKey('merge-yes'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: onMerge,
                    child: Text(l.artistMergeYes),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
