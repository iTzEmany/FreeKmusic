import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/podcast_providers.dart';
import '../../../providers/tag_providers.dart';
import '../../shell/shell_nav.dart';
import '../podcast/podcasts_screen.dart';
import '../radio/radio_screen.dart';
import '../../../providers/radio_providers.dart' show savedRadiosProvider;
import 'all_tracks_screen.dart';
import 'favorites_screen.dart';
import '../history/history_screen.dart';
import '../tags/tags_screen.dart';
import '../../../core/constants.dart';
import '../../../providers/releases_providers.dart'
    show followedArtistsProvider, releaseOptionsProvider;
import '../releases/followed_artists_screen.dart';
import 'library_genres_screen.dart';
import 'library_shortcuts.dart';

class LibraryShortcutsSection extends ConsumerWidget {
  const LibraryShortcutsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final favCount = ref.watch(favoriteCountProvider).value ?? 0;
    final tagCount = ref.watch(
      tagsProvider.select((t) => t.value?.length ?? 0),
    );
    final podcastCount = ref.watch(
      podcastsProvider.select((p) => p.value?.length ?? 0),
    );
    final radioCount = ref.watch(
      savedRadiosProvider.select((r) => r.value?.length ?? 0),
    );
    final followedCount = ref.watch(
      followedArtistsProvider.select((v) => v.value?.length ?? 0),
    );
    final releaseTopArtists = ref.watch(
      releaseOptionsProvider.select((o) => o.topArtists),
    );
    final counts = ref.watch(libraryCountsProvider).value;
    final trackCount = counts?.visible ?? 0;
    final genreCount = ref.watch(genresProvider).value?.length ?? 0;
    final downloadedCount =
        ref.watch(downloadedNoPlaylistCountProvider).value ?? 0;
    void open(Widget w) => ShellNav.open<void>(context, w);
    return LibraryShortcuts(
      items: [
        LibraryShortcut(
          label: l.navFavorites,
          meta: l.tracksCount(favCount),
          onTap: () => open(const FavoritesScreen()),
        ),
        LibraryShortcut(
          label: l.allTracks,
          meta: l.withHiddenNote(l.tracksCount(trackCount), counts?.hidden ?? 0),
          onTap: () => open(const AllTracksScreen()),
        ),
        LibraryShortcut(
          label: l.historyTitle,
          meta: l.libraryHistorySub,
          onTap: () => open(const HistoryScreen()),
        ),
        LibraryShortcut(
          label: l.podcastsTitle,
          meta: l.podcastsSubtitle(podcastCount),
          onTap: () => open(const PodcastsScreen()),
        ),
        LibraryShortcut(
          label: l.radioTitle,
          meta: radioCount == 0
              ? l.homeRadioLive
              : l.radioLibrarySubtitle(radioCount),
          onTap: () => open(const RadioScreen()),
        ),
        if (kEnableYoutube && (followedCount > 0 || releaseTopArtists))
          LibraryShortcut(
            label: l.releasesFollowedLibrary,
            meta: l.artistsCount(followedCount),
            onTap: () => open(const FollowedArtistsScreen()),
          ),
        LibraryShortcut(
          label: l.genresTitle,
          meta: l.genresCount(genreCount),
          onTap: () => open(const LibraryGenresScreen()),
        ),
        LibraryShortcut(
          label: l.tagsTitle,
          meta: l.tagsCount(tagCount),
          onTap: () => open(const TagsScreen()),
        ),
        LibraryShortcut(
          label: l.downloadedNoPlaylist,
          meta: l.tracksCount(downloadedCount),
          onTap: () => open(const AllTracksScreen(downloadedNoPlaylist: true)),
        ),
      ],
    );
  }
}
