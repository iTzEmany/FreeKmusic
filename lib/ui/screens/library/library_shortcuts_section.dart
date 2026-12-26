import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../data/repositories/library_entries.dart';
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/list_sort_providers.dart';
import '../../../providers/playlist_delete_providers.dart';
import '../../../providers/podcast_providers.dart';
import '../../../providers/radio_providers.dart' show savedRadiosProvider;
import '../../../providers/releases_providers.dart' show followedArtistsProvider, releaseOptionsProvider;
import '../../../providers/smart_playlist_providers.dart';
import '../../shell/shell_nav.dart';
import '../../widgets/cc_app_bar.dart';
import '../history/history_screen.dart';
import '../playlists/playlists_screen.dart';
import '../podcast/podcasts_screen.dart';
import '../radio/radio_screen.dart';
import '../releases/followed_artists_screen.dart';
import 'albums_screen.dart';
import 'all_tracks_screen.dart';
import 'artists_screen.dart';
import 'favorites_screen.dart';
import 'library_big_shortcuts.dart';
import 'library_entry_parts.dart';
import 'library_genres_screen.dart';
import 'library_shortcuts.dart';

/// The Library page's buttons: Playlists, Albums and Artists big, the other eight compact.
class LibraryShortcutsSection extends ConsumerWidget {
  const LibraryShortcutsSection({super.key});

  /// The cover of the first item of that list, in the list's own order.
  Widget Function(double)? _cover(WidgetRef ref, LibraryKind kind, ListScreen screen) {
    final sort = ref.watch(listSortProvider(screen));
    final entries = ref.watch(libraryEntriesProvider((kind, sort.key, sort.ascending))).value;
    // Not the unknown artist, which is not counted either.
    final first = entries?.where((e) => e is! ArtistEntry || e.artist.key.isNotEmpty).firstOrNull;
    return first == null ? null : (size) => libraryEntryCover(first, size);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final int playlistCount =
        ref.watch(playlistsProvider.select((p) => p.value?.length ?? 0)) +
        ref.watch(smartPlaylistsProvider.select((p) => p.value?.length ?? 0));
    final albumCount = ref.watch(albumsProvider.select((a) => a.value?.length ?? 0));
    final artistCount = ref.watch(
      artistsProvider.select((a) => a.value?.where((x) => x.key.isNotEmpty).length ?? 0),
    );
    final favCount = ref.watch(favoriteCountProvider).value ?? 0;
    final podcastCount = ref.watch(podcastsProvider.select((p) => p.value?.length ?? 0));
    final radioCount = ref.watch(savedRadiosProvider.select((r) => r.value?.length ?? 0));
    final followedCount = ref.watch(followedArtistsProvider.select((v) => v.value?.length ?? 0));
    final releaseTopArtists = ref.watch(releaseOptionsProvider.select((o) => o.topArtists));
    final counts = ref.watch(libraryCountsProvider).value;
    final trackCount = counts?.visible ?? 0;
    final genreCount = ref.watch(genresProvider).value?.length ?? 0;
    final downloadedCount = ref.watch(downloadedNoPlaylistCountProvider).value ?? 0;
    void open(Widget w) => ShellNav.open<void>(context, w);
    LibraryShortcut compact(String label, IconData icon, String meta, int? count, Widget page) =>
        LibraryShortcut(label: label, icon: icon, meta: meta, dim: count == 0, onTap: () => open(page));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LibraryBigShortcuts(
          items: [
            LibraryBigShortcut(
              label: l.navPlaylists,
              count: playlistCount,
              icon: Icons.queue_music_rounded,
              cover: _cover(ref, LibraryKind.playlist, ListScreen.playlists),
              onTap: () => open(Scaffold(appBar: CcAppBar(title: l.navPlaylists), body: const PlaylistsScreen())),
            ),
            LibraryBigShortcut(
              label: l.albums,
              count: albumCount,
              icon: Icons.album_rounded,
              cover: _cover(ref, LibraryKind.album, ListScreen.albums),
              onTap: () => open(const AlbumsScreen()),
            ),
            LibraryBigShortcut(
              label: l.artists,
              count: artistCount,
              icon: Icons.person_rounded,
              cover: _cover(ref, LibraryKind.artist, ListScreen.artists),
              onTap: () => open(const ArtistsScreen()),
            ),
          ],
        ),
        LibraryShortcuts(
          library: true,
          items: [
            compact(l.navFavorites, Icons.favorite_border_rounded, l.tracksCount(favCount), favCount,
                const FavoritesScreen()),
            if (kEnableYoutube && (followedCount > 0 || releaseTopArtists))
              compact(l.releasesFollowedLibrary, Icons.person_add_alt_rounded, l.artistsCount(followedCount),
                  followedCount, const FollowedArtistsScreen()),
            compact(l.allTracks, Icons.music_note_rounded,
                l.withHiddenNote(l.tracksCount(trackCount), counts?.hidden ?? 0), trackCount, const AllTracksScreen()),
            compact(l.genresTitle, Icons.category_outlined, l.genresCount(genreCount), genreCount,
                const LibraryGenresScreen()),
            compact(l.podcastsTitle, Icons.podcasts_rounded, l.podcastsSubtitle(podcastCount), podcastCount,
                const PodcastsScreen()),
            compact(l.radioTitle, Icons.radio_rounded,
                radioCount == 0 ? l.homeRadioLive : l.radioLibrarySubtitle(radioCount), null, const RadioScreen()),
            compact(l.historyTitle, Icons.history_rounded, l.libraryHistorySub, null, const HistoryScreen()),
            compact(l.downloadedNoPlaylist, Icons.download_done_rounded, l.tracksCount(downloadedCount),
                downloadedCount, const AllTracksScreen(downloadedNoPlaylist: true)),
          ],
        ),
      ],
    );
  }
}
