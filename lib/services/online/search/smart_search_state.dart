import '../../../core/online/yt_types.dart';
import '../../../core/online/ytm_artist.dart';
import '../catalog/ytm_album_search.dart' show YtmAlbumHit;
import '../catalog/ytm_playlist_parser.dart' show YtmPlaylistHit;
import 'merge_results.dart';
import 'query_intent.dart';
import 'query_match.dart' show MediaKind;


enum NoticeKind { rateLimited, offline, failed }

/// Why a source gave nothing, for the line above the results.
class SearchNotice {
  const SearchNotice(this.source, this.kind);

  final MediaKind source;
  final NoticeKind kind;

  @override
  bool operator ==(Object other) =>
      other is SearchNotice && other.source == source && other.kind == kind;

  @override
  int get hashCode => Object.hash(source, kind);
}

/// What the page shows at one moment of a search. Rows already shown keep
/// their place in the next state: late answers are merged into their row or
/// added at the end.
class SmartSearchState {
  const SmartSearchState({
    required this.query,
    this.queryKind = QueryKind.text,
    this.listingUrl,
    this.intent = SearchIntent.songs,
    this.intentKnown = true,
    this.card,
    this.best = const [],
    this.others = const [],
    this.noneSure = false,
    this.pending = const {},
    this.notices = const [],
    this.artists = const [],
    this.albums = const [],
    this.playlists = const [],
    this.error,
  });

  /// Every source failed with [error].
  const SmartSearchState.failed(String query, Object error)
    : this(query: query, error: error);

  final String query;
  final QueryKind queryKind;

  /// For [QueryKind.listing]: the playlist or channel to list; nothing is searched.
  final String? listingUrl;
  final SearchIntent intent;

  /// [intent] is a real answer (the top card came, or the rows told what the
  /// card could not), not the default of a page still waiting for it.
  final bool intentKnown;
  final TopCard? card;

  /// «Migliori risultati» and «Altri risultati».
  final List<SmartResult> best, others;

  /// Nothing was sure: [best] holds the top few anyway.
  final bool noneSure;

  /// Sources that have not answered yet.
  final Set<MediaKind> pending;
  final List<SearchNotice> notices;

  /// The «Artisti» and «Album» rows (at most 10 each). A bonus: empty
  /// when their request failed or the budget was used up, never an error.
  final List<YtmArtistRef> artists;
  final List<YtmAlbumHit> albums;

  /// The «Playlist» row, same rules (full flavor only).
  final List<YtmPlaylistHit> playlists;

  /// Every source failed: the first error ([YtException] for the known ones).
  final Object? error;

  bool get loading => pending.isNotEmpty;

  /// «Nella tua libreria» and the duplicate filter (D-399, D-400) apply: text
  /// for a song, and only once the intent is known, so they never come and go.
  bool get showsLibrary =>
      queryKind == QueryKind.text && intentKnown && libraryAppliesTo(intent);

  SmartSearchState copyWith({
    TopCard? card,
    SearchIntent? intent,
    bool? intentKnown,
    List<SmartResult>? best,
    List<SmartResult>? others,
    bool? noneSure,
    Set<MediaKind>? pending,
    List<SearchNotice>? notices,
    List<YtmArtistRef>? artists,
    List<YtmAlbumHit>? albums,
    List<YtmPlaylistHit>? playlists,
    Object? error,
  }) => SmartSearchState(
    query: query,
    queryKind: queryKind,
    listingUrl: listingUrl,
    intent: intent ?? this.intent,
    intentKnown: intentKnown ?? this.intentKnown,
    card: card ?? this.card,
    best: best ?? this.best,
    others: others ?? this.others,
    noneSure: noneSure ?? this.noneSure,
    pending: pending ?? this.pending,
    notices: notices ?? this.notices,
    artists: artists ?? this.artists,
    albums: albums ?? this.albums,
    playlists: playlists ?? this.playlists,
    error: error ?? this.error,
  );
}
