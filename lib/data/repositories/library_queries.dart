
import 'track_trim.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sort_spec.dart';
import 'track_order_sql.dart';
import 'light_tracks.dart';
import 'favorite_collections_repository.dart' show favoriteAlbumKey;
import 'track_kinds.dart';
import '../db/chunked.dart';

class AlbumSummary {
  const AlbumSummary({
    required this.albumKey,
    required this.title,
    required this.artist,
    required this.variousArtists,
    required this.trackCount,
    required this.durationMs,
    required this.year,
    required this.coverKey,
    this.lastPlayedAt,
    this.addedAt = 0,
    this.playCount = 0,
  });

  final String albumKey;
  final String? title; // null = unknown album
  final String? artist;
  final bool variousArtists;
  final int trackCount, durationMs;
  final int? year;
  final String? coverKey;

  /// Latest play of any of its tracks (epoch ms), null if never played.
  final int? lastPlayedAt;

  /// Latest `addedAt` of its tracks.
  final int addedAt;

  /// Sum of the plays of its tracks.
  final int playCount;
}

class GenreSummary {
  const GenreSummary(this.name, this.trackCount, [this.coverKey]);

  final String name;
  final int trackCount;

  /// The cover of one of its tracks (null: none).
  final String? coverKey;
}

class ArtistSummary {
  const ArtistSummary({
    required this.key,
    required this.name,
    required this.trackCount,
    required this.albumCount,
    this.coverKey,
    this.lastPlayedAt,
    this.addedAt = 0,
    this.playCount = 0,
    this.durationMs = 0,
  });

  final String key; // lowercase trimmed; '' = unknown artist
  final String? name;
  final int trackCount, albumCount;

  /// Cover most present among the artist's tracks.
  final String? coverKey;
  final int? lastPlayedAt;
  final int addedAt;

  /// Sum of the plays and of the durations of its tracks.
  final int playCount, durationMs;
}

/// The cover of an album group: the album's hand-picked one, else an automatic one, else any.
const albumCoverSql = "COALESCE(MIN(CASE WHEN cover_source = 1 THEN cover_key END), MIN(CASE WHEN cover_source = 0 THEN cover_key END), MIN(cover_key))";

/// The columns an [AlbumSummary] is built from (add `WHERE ... GROUP BY album_key`).
final albumSelectSql = '''
SELECT album_key,
  MIN(album) AS album,
  MAX(album_artist) AS album_artist,
  MIN(artist) AS artist,
  COUNT(DISTINCT lower(trim(COALESCE(artist, '')))) AS artist_count,
  COUNT(*) AS track_count,
  SUM(${playedDurationSql()}) AS duration_ms,
  MAX(year) AS year,
  $albumCoverSql AS cover_key,
  MAX(last_played_at) AS last_played,
  MAX(added_at) AS added,
  SUM(CASE WHEN $statsIncludedBareSql THEN play_count ELSE 0 END) AS plays,
  SUM(size_bytes) AS size_bytes
FROM tracks
''';

/// One row of [albumSelectSql] as an [AlbumSummary].
AlbumSummary albumSummaryFromRow(QueryRow r) {
  final albumArtist = r.read<String?>('album_artist');
  final count = r.read<int>('artist_count');
  return AlbumSummary(
    albumKey: r.read<String>('album_key'),
    title: r.read<String?>('album'),
    artist: albumArtist ?? r.read<String?>('artist'),
    variousArtists: albumArtist == null && count > 1,
    trackCount: r.read<int>('track_count'),
    durationMs: r.read<int?>('duration_ms') ?? 0,
    year: r.read<int?>('year'),
    coverKey: r.read<String?>('cover_key'),
    lastPlayedAt: r.read<int?>('last_played'),
    addedAt: r.read<int?>('added') ?? 0,
    playCount: r.read<int?>('plays') ?? 0,
  );
}

/// The latest play of a `Plays.context` value ([context] is the raw column).
class LastPlay {
  const LastPlay(this.context, this.track, this.at, {this.contextName, this.contextUuid});
  final int? context;

  /// `Plays.contextUuid` (the playlist uuid), null on plays from before v29.
  final String? contextUuid;

  /// `Plays.contextName` (the album or playlist name), when set.
  final String? contextName;
  final Track track;
  final int at;
}

/// [LibraryQueries.watchLastPlayPerContext]. SQLite gives the bare columns (t.*, p.context_name) of the row
/// holding the MAX. `CROSS JOIN` fixes the order: the period first through `plays_at` (as in `listensSinceSql`).
final lastPlayPerContextSql =
    'SELECT p.context AS context, p.context_name AS context_name, p.context_uuid AS context_uuid, MAX(p.played_at) AS at, t.* FROM plays p '
    'CROSS JOIN tracks t ON t.id = p.track_id '
    "WHERE p.played_at >= ? AND t.missing = 0 AND t.ignored = 0 AND ${libraryRowSql('t')} "
    'GROUP BY p.context';

class LibraryQueries {
  LibraryQueries(this._db);

  final AppDatabase _db;

  AlbumSummary _album(QueryRow r) => albumSummaryFromRow(r);

  Stream<List<AlbumSummary>> watchAlbums({LibraryFilter filter = LibraryFilter.all}) {
    return _db
        .customSelect(
          '$albumSelectSql WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql(null, filter)} GROUP BY album_key ORDER BY album COLLATE NOCASE',
          readsFrom: {_db.tracks},
        )
        .watch()
        .map((rows) => rows.map(_album).toList());
  }

  Stream<List<AlbumSummary>> watchArtistAlbums(String artistKey) {
    return _db
        .customSelect(
          '$albumSelectSql WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} AND album_key IN ('
          "SELECT album_key FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} AND lower(trim(COALESCE(artist, ''))) = ?) "
          'GROUP BY album_key ORDER BY year DESC, album COLLATE NOCASE',
          variables: [Variable<String>(artistKey)],
          readsFrom: {_db.tracks},
        )
        .watch()
        .map((rows) => rows.map(_album).toList());
  }

  /// Artists grouped by lower-cased name. The cover is the one most present
  /// among the artist's tracks, found in a single pass (a per-artist subquery
  /// scanned the whole table once per artist: 5 s at 50 000 tracks).
  Stream<List<ArtistSummary>> watchArtists({LibraryFilter filter = LibraryFilter.all}) {
    return _db
        .customSelect(
          '''
WITH cov AS (
  SELECT lower(trim(COALESCE(artist, ''))) AS k, cover_key, SUM(cover_source < 2) AS n
  FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql(null, filter)} AND cover_key IS NOT NULL GROUP BY k, cover_key
),
best AS (
  SELECT k, cover_key FROM (
    SELECT k, cover_key,
      ROW_NUMBER() OVER (PARTITION BY k ORDER BY n DESC, cover_key) AS rn
    FROM cov
  ) WHERE rn = 1
)
SELECT g.k AS k, g.name AS name, g.track_count AS track_count,
  g.album_count AS album_count, g.last_played AS last_played,
  g.added AS added, g.plays AS plays, g.duration AS duration,
  best.cover_key AS cover_key
FROM (
  SELECT lower(trim(COALESCE(artist, ''))) AS k, MIN(artist) AS name,
    COUNT(*) AS track_count, COUNT(DISTINCT album_key) AS album_count,
    MAX(last_played_at) AS last_played, MAX(added_at) AS added,
    SUM(CASE WHEN ${statsIncludedSql()} THEN play_count ELSE 0 END) AS plays, SUM(${playedDurationSql()}) AS duration
  FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql(null, filter)} GROUP BY k
) g
LEFT JOIN best ON best.k = g.k
ORDER BY g.k COLLATE NOCASE
''',
          readsFrom: {_db.tracks},
        )
        .watch()
        .map((rows) => [
              for (final r in rows)
                ArtistSummary(
                  key: r.read<String>('k'),
                  name: r.read<String?>('name'),
                  trackCount: r.read<int>('track_count'),
                  albumCount: r.read<int>('album_count'),
                  coverKey: r.read<String?>('cover_key'),
                  lastPlayedAt: r.read<int?>('last_played'),
                  addedAt: r.read<int?>('added') ?? 0,
                  playCount: r.read<int?>('plays') ?? 0,
                  durationMs: r.read<int?>('duration') ?? 0,
                ),
            ]);
  }

  /// The library artist called [name] (SQL `lower` on both sides, so the key
  /// is the one of [watchArtists]); null when no visible library track has it. No cover.
  Future<ArtistSummary?> artistNamed(String name) async {
    final r = await _db
        .customSelect(
          "SELECT MIN(lower(trim(COALESCE(artist, '')))) AS k, MIN(artist) AS name, "
          'COUNT(*) AS n, COUNT(DISTINCT album_key) AS albums '
          'FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} '
          "AND lower(trim(COALESCE(artist, ''))) = lower(trim(?))",
          variables: [Variable<String>(name)],
          readsFrom: {_db.tracks},
        )
        .getSingle();
    final n = r.read<int>('n');
    if (n == 0) return null;
    return ArtistSummary(
      key: r.read<String>('k'),
      name: r.read<String?>('name'),
      trackCount: n,
      albumCount: r.read<int>('albums'),
    );
  }

  /// Every track of an artist (same grouping key as [watchArtists]), by
  /// album, then disc and track number.
  Stream<List<Track>> watchArtistTracks(String artistKey) {
    return _db
        .customSelect(
          'SELECT ${lightTrackColumns(_db)} FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} '
          "AND lower(trim(COALESCE(artist, ''))) = ? "
          'ORDER BY album COLLATE NOCASE, disc_number, track_number, '
          'title COLLATE NOCASE',
          variables: [Variable<String>(artistKey)],
          readsFrom: {_db.tracks},
        )
        .watch()
        .map((rows) => [for (final r in rows) _db.tracks.map(r.data)]);
  }

  /// The latest play of each `Plays.context` value of the last 90 days (the
  /// `plays_at` index; no migration), with its track (home «Riprendi», D-671).
  /// Missing or ignored tracks are filtered before the grouping, so the
  /// context falls back to its latest valid play.
  Stream<List<LastPlay>> watchLastPlayPerContext() {
    final since = DateTime.now()
        .subtract(const Duration(days: 90))
        .millisecondsSinceEpoch;
    return _db
        .customSelect(
          lastPlayPerContextSql,
          variables: [Variable<int>(since)],
          readsFrom: {_db.plays, _db.tracks},
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              LastPlay(
                r.read<int?>('context'),
                _db.tracks.map(r.data),
                r.read<int>('at'),
                contextName: r.read<String?>('context_name'),
                contextUuid: r.read<String?>('context_uuid'),
              ),
          ],
        );
  }

  /// How many tracks of the album [albumKey] (disc, number order) come up to [trackId], itself
  /// included; 0 when it is no longer in it. Read-only (the ring of «Riprendi»).
  Future<int> reachedIndexInAlbum(String albumKey, int trackId) async {
    final canon = favoriteAlbumKey(albumKey);
    final rows = await (_db.select(_db.tracks)
          ..where((t) => t.albumKey.isIn([canon, 'stream|$canon']) &
              t.missing.equals(false) &
              t.ignored.equals(false) &
              isLibraryRow(t))
          ..orderBy([
            (t) => OrderingTerm.asc(t.discNumber),
            (t) => OrderingTerm.asc(t.trackNumber),
            (t) => OrderingTerm(expression: t.title.collate(Collate.noCase)),
          ]))
        .get();
    return _placeOf([for (final t in rows) t.id], trackId);
  }

  /// As [reachedIndexInAlbum], for a playlist (position order).
  Future<int> reachedIndexInPlaylist(int playlistId, int trackId) async {
    final rows = await (_db.select(_db.playlistTracks)
          ..where((t) => t.playlistId.equals(playlistId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    return _placeOf([for (final r in rows) r.trackId], trackId);
  }

  static int _placeOf(List<int> ids, int trackId) {
    final i = ids.indexOf(trackId);
    return i < 0 ? 0 : i + 1;
  }

  /// The most played tracks (never-played ones excluded).
  Stream<List<Track>> watchTopTracks({int limit = 10}) {
    return _db
        .customSelect(
          'SELECT ${lightTrackColumns(_db)} FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} AND play_count > 0 AND ${statsIncludedSql()} '
          'ORDER BY play_count DESC, last_played_at DESC, title COLLATE NOCASE '
          'LIMIT ?',
          variables: [Variable<int>(limit)],
          readsFrom: {_db.tracks},
        )
        .watch()
        .map((rows) => [for (final r in rows) _db.tracks.map(r.data)]);
  }

  /// Genres present in the library with their track counts, biggest first.
  Stream<List<GenreSummary>> watchGenres() {
    return _db
        .customSelect(
          'SELECT trim(genre) AS g, COUNT(*) AS n, MAX(cover_key) AS c FROM tracks '
          "WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} AND genre IS NOT NULL AND trim(genre) <> '' "
          'GROUP BY lower(trim(genre)) ORDER BY n DESC, g COLLATE NOCASE',
          readsFrom: {_db.tracks},
        )
        .watch()
        .map((rows) => [
              for (final r in rows)
                GenreSummary(r.read<String>('g'), r.read<int>('n'), r.readNullable<String>('c')),
            ]);
  }

  /// [sort] «Predefinito»: artist, album, disc order.
  Stream<List<Track>> watchGenreTracks(String genre, {SortSpec sort = SortSpec.personal}) {
    final order = sort.key == SortKey.personal
        ? 'artist COLLATE NOCASE, album COLLATE NOCASE, disc_number, track_number, title COLLATE NOCASE'
        : trackOrderSql(sort, null);
    return _db
        .customSelect(
          'SELECT ${lightTrackColumns(_db)} FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} '
          'AND lower(trim(genre)) = lower(trim(?)) '
          'ORDER BY $order',
          variables: [Variable<String>(genre)],
          readsFrom: {_db.tracks},
        )
        .watch()
        .map((rows) => [for (final r in rows) _db.tracks.map(r.data)]);
  }

  /// The tracks of an album, under its key in either form (`stream|k` or `k`): a page opened on one form
  /// follows the album when a download or «Libera spazio» rewrites the key to the other.
  Stream<List<Track>> watchAlbumTracks(String albumKey) {
    final canon = favoriteAlbumKey(albumKey);
    return lightSelect(_db, _db.select(_db.tracks)
          ..where((t) => t.albumKey.isIn([canon, 'stream|$canon']) &
              t.missing.equals(false) &
              t.ignored.equals(false) &
              isLibraryRow(t))
          ..orderBy([
            (t) => OrderingTerm.asc(t.discNumber),
            (t) => OrderingTerm.asc(t.trackNumber),
            (t) => OrderingTerm(
                expression: t.title.collate(Collate.noCase)),
          ]))
        .watch();
  }

  /// How many of the library tracks [ids] have each genre (key `lower(trim(genre))`):
  /// the weights of the Jam suggestions (R-102).
  Future<Map<String, int>> genreCounts(List<int> ids) async {
    final out = <String, int>{};
    for (final chunk in chunked(ids)) {
      final rows = await _db
          .customSelect(
            'SELECT lower(trim(genre)) AS g, COUNT(*) AS n FROM tracks '
            "WHERE id IN (${List.filled(chunk.length, '?').join(',')}) AND missing = 0 AND ignored = 0 AND ${libraryRowSql()} "
            "AND genre IS NOT NULL AND trim(genre) <> '' GROUP BY g",
            variables: [for (final id in chunk) Variable<int>(id)],
            readsFrom: {_db.tracks},
          )
          .get();
      for (final r in rows) {
        out.update(r.read<String>('g'), (n) => n + r.read<int>('n'),
            ifAbsent: () => r.read<int>('n'));
      }
    }
    return out;
  }

  /// Up to [limit] random visible library tracks, of genre [genre] when given
  /// (compared as `lower(trim(?))` on both sides).
  Future<List<Track>> randomTracks({String? genre, int limit = 200}) async {
    final rows = await _db
        .customSelect(
          'SELECT ${lightTrackColumns(_db)} FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} '
          '${genre == null ? '' : 'AND lower(trim(genre)) = lower(trim(?)) '}'
          'ORDER BY random() LIMIT ?',
          variables: [if (genre != null) Variable<String>(genre), Variable<int>(limit)],
          readsFrom: {_db.tracks},
        )
        .get();
    return [for (final r in rows) _db.tracks.map(r.data)];
  }
}
