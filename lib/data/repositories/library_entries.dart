import '../../core/text_utils.dart';
import '../db/app_database.dart';
import '../playlist_ref.dart';
import '../sort_spec.dart';
import 'library_queries.dart';
import 'playlist_repository.dart';

/// The criteria the old `librarySort` (up to 1.9.2) knows; «numero di brani»
/// did not apply to artists (D-410). The sheet uses [ListScreen.keys].
List<SortKey> libraryKeys({bool artists = false}) => [
  SortKey.recent,
  SortKey.added,
  SortKey.title,
  SortKey.artist,
  SortKey.year,
  SortKey.plays,
  SortKey.duration,
  if (!artists) SortKey.trackCount,
];

/// The criterion saved in `librarySort`; unknown or not of the Library = recent.
SortKey libraryKeyOf(String? saved) {
  final key = SortSpec.parse(saved)?.key;
  return libraryKeys().contains(key) ? key! : SortKey.recent;
}

/// The stored name: title keeps `alpha` (D-396).
String librarySortName(SortKey key) => key == SortKey.title ? 'alpha' : key.name;

/// One row/tile of the Library: a playlist, a smart playlist, an album or an
/// artist. Each case owns its summary, so no reader has to guess which is set.
sealed class LibraryEntry {
  const LibraryEntry();

  /// A normal or a smart playlist.
  bool get isPlaylist => this is PlaylistEntry || this is SmartEntry;

  /// One «Riprendi» card per album or playlist.
  String get resumeKey => '${this is AlbumEntry ? 'album' : 'playlist'}$id';

  /// Unique inside its kind (album key, artist key, playlist id).
  String get id;
  String? get title;

  /// Tracks (album / playlist) or albums-and-tracks owner count.
  int get count;
  String? get coverKey;
  int? get lastPlayedAt;
  int get addedAt;
  int? get year => null;
  int? get playCount;
  int? get durationMs;
}

class PlaylistEntry extends LibraryEntry {
  const PlaylistEntry(this.playlist);

  final PlaylistSummary playlist;

  @override
  String get id => '${playlist.playlist.id}';
  @override
  String? get title => playlist.playlist.name;
  @override
  int get count => playlist.trackCount;
  @override
  String? get coverKey => playlist.coverKey;
  @override
  int? get lastPlayedAt => playlist.lastPlayedAt;
  @override
  int get addedAt => playlist.addedAt;
  @override
  int? get playCount => playlist.playCount;
  @override
  int? get durationMs => playlist.durationMs;
}

/// A smart playlist.
class SmartEntry extends LibraryEntry {
  const SmartEntry(this.smart);

  final SmartPlaylist smart;

  @override
  String get id => PlaylistRef(PlaylistKind.smart, smart.id).settingsKey;
  @override
  String? get title => smart.name;
  @override
  int get count => 0;
  @override
  String? get coverKey => null;
  @override
  int? get lastPlayedAt => null;
  @override
  int get addedAt => smart.createdAt;
  @override
  int? get playCount => null;
  @override
  int? get durationMs => null;
}

class AlbumEntry extends LibraryEntry {
  const AlbumEntry(this.album);

  final AlbumSummary album;

  @override
  String get id => album.albumKey;
  @override
  String? get title => album.title;
  @override
  int get count => album.trackCount;
  @override
  String? get coverKey => album.coverKey;
  @override
  int? get lastPlayedAt => album.lastPlayedAt;
  @override
  int get addedAt => album.addedAt;
  @override
  int? get year => album.year;
  @override
  int? get playCount => album.playCount;
  @override
  int? get durationMs => album.durationMs;

  /// Album artist.
  String? get artist => album.artist;
  bool get variousArtists => album.variousArtists;
}

class ArtistEntry extends LibraryEntry {
  const ArtistEntry(this.artist);

  final ArtistSummary artist;

  @override
  String get id => artist.key;
  @override
  String? get title => artist.name;
  @override
  int get count => artist.trackCount;
  @override
  String? get coverKey => artist.coverKey;
  @override
  int? get lastPlayedAt => artist.lastPlayedAt;
  @override
  int get addedAt => artist.addedAt;
  @override
  int? get playCount => artist.playCount;
  @override
  int? get durationMs => artist.durationMs;
}

/// Accent-folded; digits and symbols («#») come before the letters, so each
/// initial is one contiguous block.
String sortKeyOf(LibraryEntry e) => sortKeyOfText(e.title ?? '');

String sortKeyOfText(String text) {
  final t = normalize(text);
  return (RegExp(r'^[a-z]').hasMatch(t) ? 'b' : 'a') + t;
}

/// Mixes the collections given and orders them ([ascending] null = the criterion's own direction). Entries
/// without the value (never played, no year, no artist) come last whatever
/// the direction; ties always fall back to the alphabetical order.
List<LibraryEntry> buildLibraryEntries({
  required List<PlaylistSummary> playlists,
  required List<AlbumSummary> albums,
  required List<ArtistSummary> artists,
  List<SmartPlaylist> smart = const [],
  SortKey sort = SortKey.recent,
  bool? ascending,
}) {
  final all = <LibraryEntry>[
    for (final p in playlists) PlaylistEntry(p),
    for (final x in smart) SmartEntry(x),
    for (final a in albums) AlbumEntry(a),
    for (final a in artists) ArtistEntry(a),
  ];
  // Keys computed once per entry, not once per comparison.
  final keys = Map<LibraryEntry, String>.identity();
  for (final e in all) {
    keys[e] = sortKeyOf(e);
  }
  int alpha(LibraryEntry a, LibraryEntry b) => keys[a]!.compareTo(keys[b]!);
  final asc = ascending ?? sort.ascendingByDefault;
  Comparable<dynamic>? value(LibraryEntry e) => switch (sort) {
    SortKey.title => keys[e],
    SortKey.recent => e.lastPlayedAt,
    SortKey.added => e.addedAt == 0 ? null : e.addedAt,
    SortKey.artist => switch (e) {
      ArtistEntry(:final artist) => artist.key == '' ? null : keys[e],
      AlbumEntry(:final artist, :final variousArtists) =>
        variousArtists || artist == null || artist.trim().isEmpty
            ? null
            : sortKeyOfText(artist),
      PlaylistEntry() || SmartEntry() => null,
    },
    SortKey.year => e.year,
    SortKey.plays => e.playCount,
    SortKey.duration => e.durationMs,
    SortKey.trackCount => e is SmartEntry ? null : e.count,
    SortKey.albumCount => e is ArtistEntry ? e.artist.albumCount : null,
    _ => null,
  };
  final values = Map<LibraryEntry, Comparable<dynamic>?>.identity();
  for (final e in all) {
    values[e] = value(e);
  }
  all.sort((a, b) {
    final va = values[a], vb = values[b];
    if (va == null || vb == null) {
      return va == vb ? alpha(a, b) : (va == null ? 1 : -1);
    }
    final c = va.compareTo(vb);
    return c != 0 ? (asc ? c : -c) : alpha(a, b);
  });
  return all;
}
