
import 'dart:convert';

import 'track_trim.dart';
import 'package:drift/drift.dart';

import '../../core/artist_credits.dart';

import '../db/app_database.dart';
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
  const GenreSummary(this.name, this.trackCount, [this.coverKey, this.id]);

  final String name;
  final int trackCount;

  /// The cover of one of its tracks (null: none).
  final String? coverKey;

  /// The computed genre's id (null: a raw genre of the tags).
  final String? id;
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

  final String key; // creditKey of one artist; '' = unknown artist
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

/// The sums of one artist over the rows of its credits.
class _ArtistGroup {
  String? name;
  int tracks = 0, added = 0, plays = 0, duration = 0;
  int? lastPlayed;
  final albums = <String>{};
  final covers = <String, int>{};

  void add(QueryRow r, String? spelled) {
    if (spelled != null && (name == null || spelled.compareTo(name!) < 0)) name = spelled;
    tracks += r.read<int>('n');
    albums.add(r.read<String>('album_key'));
    final cover = r.read<String?>('cover_key');
    if (cover != null) covers[cover] = (covers[cover] ?? 0) + (r.read<int?>('hand') ?? 0);
    final at = r.read<int?>('last_played');
    if (at != null && at > (lastPlayed ?? -1)) lastPlayed = at;
    final when = r.read<int?>('added') ?? 0;
    if (when > added) added = when;
    plays += r.read<int?>('plays') ?? 0;
    duration += r.read<int?>('duration') ?? 0;
  }

  /// The most present cover, the lowest key on a tie.
  String? get _cover {
    String? best;
    for (final e in covers.entries) {
      final n = best == null ? -1 : covers[best]!;
      if (e.value > n || (e.value == n && e.key.compareTo(best!) < 0)) best = e.key;
    }
    return best;
  }

  ArtistSummary summary(String key) => ArtistSummary(
        key: key,
        name: name,
        trackCount: tracks,
        albumCount: albums.length,
        coverKey: _cover,
        lastPlayedAt: lastPlayed,
        addedAt: added,
        playCount: plays,
        durationMs: duration,
      );
}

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

  static final _visibleSql = 'missing = 0 AND ignored = 0 AND ${libraryRowSql()}';

  Selectable<QueryRow> get _creditRows => _db.customSelect(libraryCreditsSql(), readsFrom: {_db.tracks});

  /// Who is who in the credits of the visible library.
  Future<LibraryCredits> libraryCredits() async =>
      LibraryCredits([for (final r in await _creditRows.get()) r.read<String>('a')]);

  /// The credits naming the artist [key], as a JSON list (no variable limit). A key that is no
  /// single artist (an old «A, B» one) finds the credit written so.
  static String _creditsOf(String key, List<QueryRow> rows) {
    final all = [for (final r in rows) r.read<String>('a')];
    final credits = LibraryCredits(all);
    var found = [for (final c in all) if (credits.namesOf(c).any((n) => creditKey(n) == key)) c];
    if (found.isEmpty) found = [for (final c in all) if (creditKey(c) == key) c];
    return jsonEncode(found);
  }

  static const _byCredits = "COALESCE(artist, '') IN (SELECT value FROM json_each(?))";

  Stream<List<AlbumSummary>> watchArtistAlbums(String artistKey) {
    return _creditRows.watch().asyncMap((credits) async {
      final rows = await _db.customSelect(
        '$albumSelectSql WHERE $_visibleSql AND album_key IN ('
        'SELECT album_key FROM tracks WHERE $_visibleSql AND $_byCredits) '
        'GROUP BY album_key ORDER BY year DESC, album COLLATE NOCASE',
        variables: [Variable<String>(_creditsOf(artistKey, credits))],
      ).get();
      return rows.map(_album).toList();
    });
  }

  /// One row per raw credit, album and cover: [_artists] splits and merges them.
  Selectable<QueryRow> _artistRows(LibraryFilter filter) => _db.customSelect(
        '''
SELECT artist, album_key, cover_key, SUM(cover_source < 2) AS hand, COUNT(*) AS n,
  MAX(last_played_at) AS last_played, MAX(added_at) AS added,
  SUM(CASE WHEN ${statsIncludedSql()} THEN play_count ELSE 0 END) AS plays, SUM(${playedDurationSql()}) AS duration
FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql(null, filter)}
GROUP BY artist, album_key, cover_key
''',
        readsFrom: {_db.tracks},
      );

  /// A [filter] hides tracks, not who is in the library: the split reads all the credits.
  Future<List<ArtistSummary>> _artists(List<QueryRow> rows, LibraryFilter filter) async {
    final credits = filter == LibraryFilter.all
        ? LibraryCredits([for (final r in rows) r.read<String?>('artist')])
        : await libraryCredits();
    final groups = <String, _ArtistGroup>{};
    for (final r in rows) {
      final raw = r.read<String?>('artist');
      for (final name in credits.namesOf(raw)) {
        (groups[creditKey(name)] ??= _ArtistGroup()).add(r, raw == null ? null : name);
      }
    }
    return [for (final k in groups.keys.toList()..sort()) groups[k]!.summary(k)];
  }

  /// One entry per credited artist: a duet counts for both. The cover is the
  /// one most present among the artist's tracks.
  Stream<List<ArtistSummary>> watchArtists({LibraryFilter filter = LibraryFilter.all}) =>
      _artistRows(filter).watch().asyncMap((rows) => _artists(rows, filter));

  /// [watchArtists] of the whole library, once.
  Future<List<ArtistSummary>> artists() async =>
      _artists(await _artistRows(LibraryFilter.all).get(), LibraryFilter.all);

  /// The library artist called [name]; null when no visible library track credits it.
  Future<ArtistSummary?> artistNamed(String name) async {
    final key = creditKey(name);
    return (await artists()).where((a) => a.key == key).firstOrNull;
  }

  /// Every track crediting the artist (key as in [watchArtists]), by
  /// album, then disc and track number.
  Stream<List<Track>> watchArtistTracks(String artistKey) {
    return _creditRows.watch().asyncMap((credits) async {
      final rows = await _db.customSelect(
        'SELECT ${lightTrackColumns(_db)} FROM tracks WHERE $_visibleSql AND $_byCredits '
        'ORDER BY album COLLATE NOCASE, disc_number, track_number, '
        'title COLLATE NOCASE',
        variables: [Variable<String>(_creditsOf(artistKey, credits))],
      ).get();
      return [for (final r in rows) _db.tracks.map(r.data)];
    });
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

  /// What a song counts as for the Jam (phase 273): computed style, else genre, else its tag.
  static const _genreOfSong =
      "COALESCE((SELECT COALESCE(p.shown_style, p.shown_genre) FROM genre_picks p WHERE p.track_id = tracks.id), "
      "lower(trim(tracks.genre)), '')";

  /// How many of the library tracks [ids] have each genre (key [_genreOfSong]):
  /// the weights of the Jam suggestions (R-102).
  Future<Map<String, int>> genreCounts(List<int> ids) async {
    final out = <String, int>{};
    for (final chunk in chunked(ids)) {
      final rows = await _db
          .customSelect(
            'SELECT $_genreOfSong AS g, COUNT(*) AS n FROM tracks '
            "WHERE id IN (${List.filled(chunk.length, '?').join(',')}) AND missing = 0 AND ignored = 0 AND ${libraryRowSql()} "
            "AND $_genreOfSong <> '' GROUP BY g",
            variables: [for (final id in chunk) Variable<int>(id)],
            readsFrom: {_db.tracks, _db.genrePicks},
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
          '${genre == null ? '' : 'AND $_genreOfSong IN (?, lower(trim(?))) '}'
          'ORDER BY random() LIMIT ?',
          variables: [
            if (genre != null) ...[Variable<String>(genre), Variable<String>(genre)],
            Variable<int>(limit),
          ],
          readsFrom: {_db.tracks, _db.genrePicks},
        )
        .get();
    return [for (final r in rows) _db.tracks.map(r.data)];
  }
}
