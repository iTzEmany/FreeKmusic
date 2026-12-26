import 'package:codecore/data/repositories/track_trim.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/track_table.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text_utils.dart';
import '../../../data/sort_spec.dart';
import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../data/repositories/library_queries.dart' show AlbumSummary;
import '../../../data/repositories/playlist_repository.dart' show PlaylistSummary;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/favorite_collections_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/list_sort_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/list_shuffle_providers.dart' show listKeyOf;
import '../../../providers/selection_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../core/share/share_fragment.dart' show SharedKind;
import '../../shell/shell_nav.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/collection_header.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/motion.dart';
import '../../widgets/playlist_cover.dart';
import '../../widgets/section_header.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/share_collection.dart';
import '../../widgets/sort_bar.dart';
import '../../widgets/track_row.dart';
import '../../widgets/track_row_selection.dart';
import '../playlists/playlist_detail_screen.dart';
import 'album_detail_screen.dart' show AlbumDetailScreen, collectionMeta;
import 'all_tracks_screen.dart';

/// The favourites as a collection page (pinned in the Library).
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  final _search = TextEditingController();
  String _text = '';
  // A new sort or text is a new provider: keep the old list until it loads.
  AsyncValue<List<Track>>? _prevAll, _prev;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Widget> _albumSlivers(BuildContext context, List<AlbumSummary> albums) {
    final l = context.l10n;
    if (albums.isEmpty) return const [];
    return [
      SliverToBoxAdapter(child: SectionHeader(l.albums, count: '${albums.length}')),
      SliverList.builder(
        itemCount: albums.length,
        itemBuilder: (_, i) => ListTile(
          leading: CoverImage(coverKey: albums[i].coverKey, size: 48, radius: CcDims.rGrid),
          title: Text(albums[i].title ?? l.unknownAlbum, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(albums[i].variousArtists ? l.variousArtists : albums[i].artist ?? l.unknownArtist,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => ShellNav.open<void>(context, AlbumDetailScreen(album: albums[i])),
        ),
      ),
    ];
  }

  List<Widget> _playlistSlivers(BuildContext context, List<PlaylistSummary> playlists) {
    final l = context.l10n;
    if (playlists.isEmpty) return const [];
    return [
      SliverToBoxAdapter(child: SectionHeader(l.navPlaylists, count: '${playlists.length}')),
      SliverList.builder(
        itemCount: playlists.length,
        itemBuilder: (_, i) => ListTile(
          leading: PlaylistCover(
            size: 48,
            coverKeys: playlistCoverKeys(playlists[i].playlist.coverKey, [playlists[i].autoCoverKey]),
            radius: CcDims.rGrid,
          ),
          title: Text(l.playlistLabel(playlists[i].playlist.name), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(l.tracksCount(playlists[i].trackCount)),
          onTap: () => ShellNav.open<void>(context, PlaylistDetailScreen(playlist: playlists[i].playlist)),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sort = ref.watch(listSortProvider(ListScreen.favorites));
    final plain = TrackQuery(favoritesOnly: true, sort: sort);
    final query = plain.copyWith(text: _text);
    // Everything saved (header, share, download) and what the search shows.
    final everything = keepWhileLoading(ref.watch(tracksProvider(plain)), _prevAll);
    final tracks = keepWhileLoading(ref.watch(tracksProvider(query)), _prev);
    _prevAll = everything.hasError ? null : everything;
    _prev = tracks.hasError ? null : tracks;
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final ctrl = ref.read(playerControllerProvider);
    final list = tracks.value ?? const <Track>[];
    final all = everything.value ?? const <Track>[];
    for (final p in [favoriteAlbumsProvider, favoritePlaylistsProvider]) {
      ref.listen(p, (_, n) {
        if (n.hasError) AppLog.w('favourite collections failed', n.error, n.stackTrace);
      });
    }
    final allAlbums = ref.watch(favoriteAlbumsProvider).value ?? const <AlbumSummary>[];
    final allPlaylists = ref.watch(favoritePlaylistsProvider).value ?? const <PlaylistSummary>[];
    final albums = filterByText(allAlbums, _text, (AlbumSummary a) => [a.title, a.artist]);
    final playlists = filterByText(allPlaylists, _text, (PlaylistSummary p) => [l.playlistLabel(p.playlist.name)]);
    final nothingSaved = all.isEmpty && allAlbums.isEmpty && allPlaylists.isEmpty;
    const playCtx = PlayContext(PlayContextKind.favorites);
    final durationMs = all.fold<int>(0, (a, t) => a + playedDurationMs(t));
    final extent = trackRowExtentOf(context, compact);
    final key = SelectionKey.favorites.key;
    final selection = RowSelection(
      listKey: key,
      visibleIds: [for (final t in list) t.id],
    );
    final rows = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint
        ? TrackTable(
            tracks: list,
            compact: compact,
            selection: selection,
            onPlay: (_, i) => ctrl.playFromList(list, i, context: playCtx),
          )
        : EntranceScope(
              child: SliverList.builder(
                itemCount: list.length,
                itemBuilder: (_, i) => SizedBox(
                  height: extent,
                  child: EnterOnce(
                    index: i,
                    child: LiveTrackRow(
                      track: list[i],
                      compact: compact,
                      selection: selection,
                      onTap: () => ctrl.playFromList(list, i, context: playCtx),
                    ),
                  ),
                ),
              ),
            );
    final emptyState =
SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.favorite_border_rounded,
                message: l.favoritesEmptyTitle,
                help: l.favoritesEmptyHelp,
                actionLabel: l.openAllTracks,
                onAction: () =>
                    ShellNav.open<void>(context, const AllTracksScreen()),
              ),
            );

    final noResults = SliverToBoxAdapter(
      child: EmptyState(icon: Icons.search_off_rounded, message: l.noResultsFor(_text)),
    );

    // One key for the pill and Play: they must be the same list (D-534).

    final shuffleKey = listKeyOf([for (final t in all) t.id]);

    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: CollectionScaffold(
        selectionBar: SelectionBarSlot(listKey: key, tracks: list),
        title: l.navFavorites,
        name: l.navFavorites,
        cover: (s) =>
            PlaylistCover(size: s, favorites: true, radius: CcDims.rGrid),
        meta: collectionMeta(l, tracks: all.length, durationMs: durationMs),
        // The header is the whole collection: the search only narrows the rows, so nothing here jumps while typing.
        onPlay: all.isEmpty
            ? null
            : () => ctrl.playAll(
                all,
                context: playCtx,
                listKey: shuffleKey,
              ),
        downloadTracks: all,
        onShare: all.isEmpty
            ? null
            : (r) => shareTracks(context, ref, SharedKind.playlist, l.navFavorites, all, origin: r),
        scrollerCount: albums.length + playlists.length + list.length,
        shuffleIds: all.isEmpty ? null : [for (final t in all) t.id],
        shuffleKey: shuffleKey,
        slivers: [
          // First and always there, so typing never remounts it.
          SliverToBoxAdapter(
            child: PageSearchBar(controller: _search, name: l.navFavorites, onQuery: (v) => setState(() => _text = v)),
          ),
          ..._albumSlivers(context, albums),
          ..._playlistSlivers(context, playlists),
          if (all.isNotEmpty)
            SliverToBoxAdapter(
              child: SortBar(
                countLabel: l.tracksCount(list.length),
                screen: ListScreen.favorites,
                sort: sort,
                onChanged: ref.read(listSortProvider(ListScreen.favorites).notifier).set,
              ),
            ),
          SliverAsyncBody(
            value: tracks,
            onRetry: () => ref.invalidate(tracksProvider(query)),
            loading: rows,
            data: (_) => list.isEmpty && albums.isEmpty && playlists.isEmpty
                ? (nothingSaved ? emptyState : noResults)
                : rows,
          ),
        ],
      ),
    );
  }
}
