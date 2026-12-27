import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/library_search.dart';
import 'credits_providers.dart' show searchCreditedProvider;
import 'genre_list_providers.dart';
import 'library_providers.dart';
import 'playlist_delete_providers.dart' show playlistsProvider;
import 'podcast_providers.dart' show podcastsProvider;
import 'radio_providers.dart' show savedRadiosProvider;
import 'smart_playlist_providers.dart' show smartPlaylistsProvider;

/// What the Library search shows for a text: a few tracks and a few of each
/// other kind ([whole]: every match, for «Tutti»), computed once per change of
/// the data and not at every build.
final libraryResultsProvider = Provider.autoDispose
    .family<LibrarySearchResults, ({String text, bool whole})>(
      (ref, q) => searchLibrary(
        text: q.text,
        credited: q.whole ? const [] : ref.watch(searchCreditedProvider(q.text)).value ?? const [],
        tracks: ref.watch(searchTracksProvider(q.text)).value ?? const [],
        artists: ref.watch(artistsProvider).value ?? const [],
        albums: ref.watch(albumsProvider).value ?? const [],
        playlists: ref.watch(playlistsProvider).value ?? const [],
        smart: ref.watch(smartPlaylistsProvider).value ?? const [],
        genres: ref.watch(genreSummariesProvider),
        podcasts: ref.watch(podcastsProvider).value ?? const [],
        radios: ref.watch(savedRadiosProvider).value ?? const [],
        trackLimit: 5,
        sectionLimit: q.whole ? 1 << 30 : 3,
      ),
    );

/// The lens shows a skeleton, not «no results», while the track index is being
/// built, or while there is nothing to show and a list is still being read.
final libraryResultsPendingProvider = Provider.autoDispose.family<bool, String>((ref, text) {
  final tracks = ref.watch(searchTracksProvider(text));
  if (tracks.isLoading && !tracks.hasValue) return true;
  return ref.watch(libraryResultsProvider((text: text, whole: false))).isEmpty &&
      [
        ref.watch(artistsProvider),
        ref.watch(albumsProvider),
        ref.watch(playlistsProvider),
        ref.watch(smartPlaylistsProvider),
        ref.watch(genreListProvider),
        ref.watch(podcastsProvider),
        ref.watch(savedRadiosProvider),
      ].any((v) => v.isLoading && !v.hasValue);
});
