import '../../../data/sort_spec.dart';
import '../../../providers/list_shuffle_providers.dart' show libraryListKey;
import '../../../providers/track_ops.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/release_repository.dart' show RecentRelease;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/radio_providers.dart';
import '../../../providers/releases_providers.dart';
import '../../../core/constants.dart';
import '../releases/new_releases_screen.dart';
import '../releases/release_labels.dart';
import '../../../providers/clock_provider.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/net_thumbnail.dart';
import '../online/artist_page_sections.dart' show thumbAt;
import '../../widgets/cover_image.dart';
import '../../widgets/focus_ring_button.dart';
import '../../widgets/play_buttons.dart';
import '../../widgets/shelf_scroller.dart';
import '../../widgets/section_header.dart';
import '../../widgets/shuffle_button.dart';
import '../../../data/repositories/library_queries.dart' show AlbumSummary;
import '../library/album_detail_screen.dart';
import '../library/all_tracks_screen.dart';
import '../library/favorites_screen.dart';
import '../library/library_shortcuts.dart';
import '../playlists/playlists_screen.dart';
import '../radio/radio_screen.dart';
import 'cover_fan.dart';
import 'home_row.dart';

/// «Casuale su tutto»: Play for the whole library (random start if shuffle is
/// on) next to the three-state shuffle button, which only changes the mode.
class ShuffleHero extends ConsumerWidget {
  const ShuffleHero({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final counts = ref.watch(libraryCountsProvider).value;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap8,
        CcDims.margin,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wraps on two lines at most inside the box width.
          Text(
            l.homeShuffleAll,
            style: theme.displaySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  counts == null
                      ? ''
                      : l.withHiddenNote(
                          l.homeShuffleAllSub(
                            l.tracksCount(counts.visible),
                            l.hoursCount(counts.durationMs ~/ 3600000),
                          ),
                          counts.hidden,
                        ),
                  style: theme.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: CcDims.gap16),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
                child: PlayCircleButton(
                  size: 48,
                  onPressed: ref.read(trackOpsProvider).playLibrary,
                ),
              ),
              ShuffleModeButton(
                // What Play plays: the whole library, not the queue of before (D-137).
                listIds: ref.read(trackOpsProvider).libraryIds,
                listKey: libraryListKey,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Label and second line of the three shortcuts, as [ShortcutsRow] shows them
/// (the Home also measures them to choose its columns).
List<(String, String)> shortcutTexts(AppLocalizations l, WidgetRef ref) {
  final radios = ref.watch(savedRadiosProvider).value?.length ?? 0;
  return [
    (l.navFavorites, l.tracksCount(ref.watch(favoriteCountProvider).value ?? 0)),
    (l.navPlaylists, l.playlistsCount(ref.watch(playlistTotalProvider))),
    (l.radioTitle, radios == 0 ? l.homeRadioLive : l.radioLibrarySubtitle(radios)),
  ];
}

/// Favourites, Playlist and Radio: the same tiles as the Library shortcuts
/// ([LibraryShortcuts]), with the count and its unit in the subtitle.
class ShortcutsRow extends ConsumerWidget {
  const ShortcutsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final [favorites, playlists, radio] = shortcutTexts(l, ref);
    void open(Widget page) => ShellNav.open<void>(context, page);
    final saved = ref.watch(savedRadiosProvider);
    return LibraryShortcuts(
      items: [
        LibraryShortcut(
          label: favorites.$1,
          meta: favorites.$2,
          onTap: () => open(const FavoritesScreen()),
        ),
        LibraryShortcut(
          label: playlists.$1,
          meta: playlists.$2,
          onTap: () => open(const PlaylistsScreen()),
        ),
        LibraryShortcut(
          label: radio.$1,
          meta: radio.$2,
          // With nothing saved there is only something to find.
          onTap: () => saved.value?.isEmpty ?? false
              ? ShellNav.showSearch(context, ref, section: SearchSection.radio)
              : open(const RadioScreen()),
        ),
      ],
    );
  }
}

/// «Aggiunti da poco»: the fan (20 albums once open), and «Mostra tutti» for the full list by date.
class AddedLately extends ConsumerWidget {
  const AddedLately({super.key, this.wide = false});

  /// Desktop: a shelf of covers for the mouse instead of the fan.
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final albums = ref.watch(recentlyAddedAlbumsProvider);
    if (albums.isEmpty) return const SizedBox.shrink();
    return HomeBlock(
      header: SectionHeader(
        l.homeAddedLately,
        actionLabel: l.showAll,
        onAction: () {
          ShellNav.open<void>(
            context,
            const AllTracksScreen(initialSort: SortSpec.added),
          );
        },
      ),
      children: [if (wide) _AlbumShelf(albums) else CoverFan(albums: albums)],
    );
  }
}

/// «Nuove uscite»: its own block, only while there are new releases (D-671).
class NewReleasesBlock extends ConsumerWidget {
  const NewReleasesBlock({super.key, this.wide = false});

  /// Desktop: the shelf gets the mouse arrows and wheel ([ShelfScroller]).
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = kEnableYoutube
        ? (ref.watch(newReleasesCountProvider).value ?? 0)
        : 0;
    if (n <= 0) return const SizedBox.shrink();
    final l = context.l10n;
    final recent =
        ref.watch(recentReleasesProvider(30)).value ?? const <RecentRelease>[];
    // 30-day window or loading.
    if (recent.isEmpty) return const SizedBox.shrink();
    return HomeBlock(
      header: SectionHeader(
        l.newReleasesTitle,
        key: const ValueKey('resume-releases'),
        count: '$n',
        actionLabel: l.showAll,
        onAction: () => ShellNav.open<void>(context, const NewReleasesScreen()),
      ),
      children: [
        SizedBox(
          height: _releaseShelfHeight(MediaQuery.textScalerOf(context)),
          child: _scroller(
            (controller) => ListView.separated(
              controller: controller,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                CcDims.gap12,
                0,
                CcDims.gap12,
                CcDims.gap12,
              ),
              itemCount: recent.length.clamp(0, _shelfMax),
              separatorBuilder: (_, _) => const SizedBox(width: CcDims.gap12),
              itemBuilder: (_, i) => _ReleaseTile(recent[i]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _scroller(Widget Function(ScrollController? c) list) =>
      wide ? ShelfScroller(builder: (_, c) => list(c)) : list(null);
}

const _shelfMax = 8;
const _shelfCover = 96.0;
const _shelfHeight = _shelfCover + 56;
const _releaseCover = 148.0;

/// Cover, title, artist and two lines of «kind, when», at any text size.
double _releaseShelfHeight(TextScaler scaler) =>
    _releaseCover + CcDims.gap4 + CcDims.gap12 + 4 * scaler.scale(14) * 1.5;

class _ReleaseTile extends ConsumerWidget {
  const _ReleaseTile(this.release);

  final RecentRelease release;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final r = release.release;
    final found = releaseFoundLabel(l, Localizations.localeOf(context).toLanguageTag(),
        r.firstSeenAt, ref.watch(clockProvider)());
    final meta = '${releaseKindName(l, r)}, $found';
    return Semantics(
      button: true,
      label: '${r.title}, ${release.artistName}, $meta',
      excludeSemantics: true,
      onTap: () => ShellNav.open<void>(context, const NewReleasesScreen()),
      // A cover opens the full list, like «Tutti» (no page per release here).
      child: InkWell(
        key: ValueKey('shelf-release-${r.browseId}'),
        onTap: () => ShellNav.open<void>(context, const NewReleasesScreen()),
        child: SizedBox(
          width: _releaseCover,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(CcDims.rList),
                child: NetThumbnail(
                  url: thumbAt(context, r.thumbUrl, _releaseCover),
                  width: _releaseCover,
                  height: _releaseCover,
                  icon: Icons.album_rounded,
                ),
              ),
              const SizedBox(height: CcDims.gap4),
              Text(
                r.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.bodyMedium,
              ),
              Text(
                release.artistName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.bodySmall,
              ),
              Text(
                meta,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.bodySmall?.copyWith(color: r.isNew ? context.cc.accentSoft : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The recently added albums as covers on a [ShelfScroller] (desktop home).
class _AlbumShelf extends StatelessWidget {
  const _AlbumShelf(this.albums);

  final List<AlbumSummary> albums;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    return SizedBox(
      height: _shelfHeight + CcDims.gap16,
      child: ShelfScroller(
        builder: (_, controller) => ListView.separated(
          controller: controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            CcDims.gap12,
            0,
            CcDims.gap12,
            CcDims.gap12,
          ),
          itemCount: albums.length,
          separatorBuilder: (_, _) => const SizedBox(width: CcDims.gap12),
          itemBuilder: (_, i) {
            final a = albums[i];
            return Semantics(
              label:
                  '${a.title ?? l.unknownAlbum}, ${a.variousArtists ? l.variousArtists : (a.artist ?? l.unknownArtist)}',
              excludeSemantics: true,
              button: true,
              child: FocusRing(
                child: InkWell(
                  onTap: () =>
                      ShellNav.open<void>(context, AlbumDetailScreen(album: a)),
                  child: SizedBox(
                    width: _shelfCover,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CoverImage(
                          coverKey: a.coverKey,
                          size: _shelfCover,
                          radius: CcDims.rList,
                        ),
                        const SizedBox(height: CcDims.gap4),
                        Text(
                          a.title ?? l.unknownAlbum,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodyMedium,
                        ),
                        Text(
                          a.variousArtists
                              ? l.variousArtists
                              : (a.artist ?? l.unknownArtist),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
