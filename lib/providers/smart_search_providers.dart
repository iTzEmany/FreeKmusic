import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/online/catalog/collection_matcher.dart';
import '../services/online/search/merge_results.dart';
import '../services/online/net/request_budget.dart';
import '../services/online/search/query_match.dart' show libraryArtistKey;
import '../services/online/search/smart_search.dart';
import '../services/online/net/source_cooldown.dart';
import '../data/repositories/stream_key.dart' show keyOfStreamPath;
import 'database_providers.dart' show trackRepositoryProvider;
import 'library_providers.dart' show artistsProvider, libraryIndexProvider;
import 'settings_providers.dart' show settingsProvider;
import 'youtube_providers.dart';
import 'ytm_catalog_providers.dart';
import '../core/online/yt_types.dart' show YtResult;

/// The pauses of the sources that said «too many requests», kept for the session.
final sourceCooldownProvider = Provider<SourceCooldown>((ref) => SourceCooldown());

/// The 20-per-minute budget of the artist/album rows, shared with the merge suggestions (D-425).
final searchRowsLimiterProvider =
    Provider<WindowLimiter>((ref) => WindowLimiter(perMinute: kSearchRowsPerMinute));

/// The 40-per-minute budget of the link-page matching: its own, so a long
/// collection never uses up Cerca's (D-526). Only the 429 pause is shared.
final linkMatchLimiterProvider =
    Provider<WindowLimiter>((ref) => WindowLimiter(perMinute: kLinkMatchPerMinute));

/// Matches the songs of a link page; one matcher per page ([page] is its key),
/// cancelled when that page's provider is dropped.
final collectionMatcherProvider =
    Provider.autoDispose.family<CollectionMatcher, Object>((ref, page) {
  final tracks = ref.watch(trackRepositoryProvider);
  final matcher = CollectionMatcher(
    youtube: ref.watch(youtubeServiceProvider),
    cooldown: ref.watch(sourceCooldownProvider),
    limiter: ref.watch(linkMatchLimiterProvider),
    library: () => ref.read(libraryIndexProvider).value,
    trackById: tracks.getById,
    thresholds: () {
      return ref.read(settingsProvider).importThresholds;
    },
  );
  ref.onDispose(matcher.cancel);
  return matcher;
});

/// Keys of the artists in the library, rebuilt only when the library's artists
/// change; the online search favours their results for a phrase with no artist.
final libraryArtistKeysProvider = Provider<Set<String>>((ref) {
  final artists = ref.watch(artistsProvider).value ?? const [];
  final keys = {for (final a in artists) libraryArtistKey(a.name ?? '')};
  return keys..remove('');
});

/// The engine; holds the 10-minute copy of recent searches.
final smartSearchEngineProvider = Provider<SmartSearch>((ref) => SmartSearch(
      youtube: ref.watch(youtubeServiceProvider),
      catalog: ref.watch(ytmCatalogProvider),
      cooldown: ref.watch(sourceCooldownProvider),
      rowsLimiter: ref.watch(searchRowsLimiterProvider),
      libraryArtists: () => ref.read(libraryArtistKeysProvider),
    ));

/// One online search. [serial] makes a new submit of the same text a new
/// request (the page counts them); with `refresh` the saved copy is skipped.
/// Leaving a request (the page asks for another one) disposes it, which
/// cancels the stream and so drops the answers still on their way.
typedef SmartSearchRequest = ({String query, bool refresh, int serial, bool videoOnly});

final smartSearchProvider = StreamProvider.autoDispose
    .family<SmartSearchState, SmartSearchRequest>((ref, request) {
  return ref.watch(smartSearchEngineProvider).run(
        request.query,
        ref.read(ytmLanguageProvider),
        refresh: request.refresh,
        videoOnly: request.videoOnly,
      );
});

/// D-389: the results (by primary id) that are already a song of the library or a download, whatever the video.
/// They stay listed, with their check; the value is the stream key when the song is only saved for streaming.
/// Worked out once per result (the key is the state itself), not per row.
final ownedRowsProvider = Provider.autoDispose.family<Map<String, String?>, SmartSearchState>((ref, s) {
  if (!s.showsLibrary) return const {};
  final index = ref.watch(libraryIndexProvider).value;
  if (index == null) return const {};
  final downloads = ref.watch(downloadIndexProvider).value;
  String? path(YtResult r) => downloads?.pathFor(r.id, source: r.source);
  return {
    for (final r in [...s.best, ...s.others])
      if (ownedMatch(r, index, downloadPath: path) case final hit?) r.primary.id: keyOfStreamPath(hit.track?.path ?? ''),
  };
});
