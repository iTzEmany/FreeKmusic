import 'dart:async';

import 'track_trim.dart';
import 'package:drift/drift.dart';

import '../../core/import_row.dart';
import '../rules/rule_ast.dart';
import '../rules/rule_country.dart';
import '../rules/rule_sql.dart';
import '../db/app_database.dart';
import 'artist_info_repository.dart' show ArtistInfoRepository;
import 'hidden_playlists.dart';
import 'light_tracks.dart';
import '../db/chunked.dart';
import 'track_kinds.dart';

enum SortOption { defaultOrder, title, artist, album, year, addedAt, duration }

/// A row of [TrackRepository.previewByRules]: the track and the indexes (in the `cards` given)
/// of the cards it satisfies.
typedef RulePreviewRow = ({Track track, List<int> cards});

/// See [TrackRepository.watchCounts].
typedef LibraryCounts = ({int visible, int hidden, int durationMs});

class TrackRepository {
  TrackRepository(this._db);

  final AppDatabase _db;

  /// The database this repository reads (for siblings built over the same one).
  AppDatabase get db => _db;

  Future<Track?> byPath(String path) => (_db.select(
    _db.tracks,
  )..where((t) => t.path.equals(path))).getSingleOrNull();

  /// Every library music track as a list row, in no particular order (the
  /// daylist sorts them itself): no `ORDER BY`, no long texts.
  Future<List<Track>> musicLight() => lightSelect(
    _db,
    _db.select(_db.tracks)..where(
      (t) =>
          t.missing.equals(false) &
          t.ignored.equals(false) &
          isLibraryRow(t),
    ),
  ).get();

  Stream<List<Track>> watchTracks({
    String query = '',
    SortOption sort = SortOption.defaultOrder,
    bool favoritesOnly = false,
    LibraryFilter filter = LibraryFilter.all,
  }) {
    final q = _db.select(_db.tracks)
      ..where((t) {
        Expression<bool> cond =
            t.missing.equals(false) &
            t.ignored.equals(false) &
            isLibraryRow(t, filter);
        if (favoritesOnly) cond = cond & t.isFavorite.equals(true);
        final text = query.trim();
        if (text.isNotEmpty) {
          final pattern = '%${_escapeLike(text)}%';
          cond =
              cond &
              (t.title.like(pattern, escapeChar: r'\') |
                  t.artist.like(pattern, escapeChar: r'\') |
                  t.album.like(pattern, escapeChar: r'\'));
        }
        return cond;
      })
      ..orderBy(_orderFor(sort));
    return lightSelect(_db, q).watch();
  }

  /// Downloaded = the folder, or under one of the [prefixes] (download
  /// locations), or listed in [paths] (the download index).
  Expression<bool> _downloadedNoPlaylist($TracksTable t, int? folderId, List<String> prefixes, Set<String> paths) =>
      t.missing.equals(false) &
      t.ignored.equals(false) &
      t.kind.equals(kMusicKind) &
      (t.folderId.equals(folderId ?? -1) |
          // Literals, not bound variables: the index can outgrow SQLite's variable limit.
          t.path.isInExp([for (final x in paths) Constant(x)]) |
          [for (final x in prefixes) t.path.substr(1, x.runes.length).equals(x)]
              .fold<Expression<bool>>(const Constant(false), (a, b) => a | b)) &
      // Only visible playlists count: «Scarica album» keeps its tracks in a
      // hidden technical one.
      notExistsQuery(
        _db.select(_db.playlistTracks)..where(
          (pt) =>
              pt.trackId.equalsExp(t.id) &
              existsQuery(
                _db.select(_db.playlists)..where(
                  (pl) => pl.id.equalsExp(pt.playlistId) & _db.isPlaylistVisible(pl),
                ),
              ),
        ),
      );

  /// Music tracks of the download folder that sit in no normal playlist (D-485).
  /// Favourites and smart playlists (rules only, no `playlist_tracks` rows) do
  /// not count; shadow rows (`kind = 2`) and episodes (`kind = 1`) are out.
  Stream<List<Track>> watchDownloadedWithoutPlaylist({
    int? folderId,
    List<String> prefixes = const [],
    Set<String> paths = const {},
    SortOption sort = SortOption.defaultOrder,
  }) {
    final q = _db.select(_db.tracks)
      ..where((t) => _downloadedNoPlaylist(t, folderId, prefixes, paths))
      ..orderBy(_orderFor(sort));
    return lightSelect(_db, q).watch();
  }

  /// How many tracks [watchDownloadedWithoutPlaylist] lists, without loading them.
  Stream<int> watchDownloadedWithoutPlaylistCount({
    int? folderId,
    List<String> prefixes = const [],
    Set<String> paths = const {},
  }) {
    final c = _db.tracks.id.count();
    final q = _db.selectOnly(_db.tracks)
      ..addColumns([c])
      ..where(_downloadedNoPlaylist(_db.tracks, folderId, prefixes, paths));
    return q.map((r) => r.read(c)!).watchSingle();
  }

  List<OrderingTerm Function($TracksTable)> _orderFor(SortOption sort) {
    OrderingTerm nocase(Expression<String> e) =>
        OrderingTerm(expression: e.collate(Collate.noCase));
    return switch (sort) {
      SortOption.title => [(t) => nocase(t.title)],
      SortOption.artist => [(t) => nocase(t.artist), (t) => nocase(t.title)],
      SortOption.album => [
        (t) => nocase(t.album),
        (t) => OrderingTerm.asc(t.discNumber),
        (t) => OrderingTerm.asc(t.trackNumber),
      ],
      SortOption.year => [
        (t) => OrderingTerm.desc(t.year),
        (t) => nocase(t.title),
      ],
      SortOption.addedAt => [(t) => OrderingTerm.desc(t.addedAt)],
      SortOption.duration => [(t) => OrderingTerm.desc(CustomExpression<int>(playedDurationSql()))],
      SortOption.defaultOrder => [
        (t) => OrderingTerm.asc(t.albumKey),
        (t) => OrderingTerm.asc(t.discNumber),
        (t) => OrderingTerm.asc(t.trackNumber),
        (t) => nocase(t.title),
      ],
    };
  }

  /// The `ORDER BY` of [sort] in SQL (the same orders as [watchTracks]), or a
  /// shuffle that stays the same for a given [randomSeed].
  static String _orderSql(
    SortOption sort,
    int? randomSeed, {
    bool mostPlayed = false,
  }) {
    if (mostPlayed) {
      return 'play_count DESC, COALESCE(last_played_at, 0) DESC, title COLLATE NOCASE';
    }
    if (randomSeed != null) {
      // Not linear in the id (a seed would only rotate the order).
      final s = randomSeed.abs() % 1000003;
      return '(((((id + $s) * (id + $s)) % 1000003) * 104729) + id * 7919) % 1000003, id';
    }
    return switch (sort) {
      SortOption.title => 'title COLLATE NOCASE',
      SortOption.artist => 'artist COLLATE NOCASE, title COLLATE NOCASE',
      SortOption.album => 'album COLLATE NOCASE, disc_number, track_number',
      SortOption.year => 'year DESC, title COLLATE NOCASE',
      SortOption.addedAt => 'added_at DESC',
      SortOption.duration => '${playedDurationSql()} DESC',
      SortOption.defaultOrder =>
        'album_key, disc_number, track_number, title COLLATE NOCASE',
    };
  }

  ({String sql, List<Variable> vars}) _byRules(
    RuleExpr rules,
    SortOption sort,
    int? limit,
    int? randomSeed,
    int nowMs,
    Map<String, List<String>> countryArtists, {
    bool mostPlayed = false,
    List<RuleExpr> cards = const [],
  }) {
    final q = toSql(rules, nowMs: nowMs, countryArtists: countryArtists);
    // One 0/1 column per card, before the WHERE: its variables come first.
    final flags = [for (final c in cards) toSql(c, nowMs: nowMs, countryArtists: countryArtists)];
    final vars = [for (final f in flags) ...f.vars, ...q.vars];
    final lim = limit == null ? '' : ' LIMIT ?';
    if (limit != null) vars.add(Variable<int>(limit));
    return (
      sql:
          'SELECT ${lightTrackColumns(_db)}'
          '${[for (var i = 0; i < flags.length; i++) ', CASE WHEN (${flags[i].where}) THEN 1 ELSE 0 END AS card_$i'].join()} '
          'FROM tracks WHERE ${q.where} '
          'ORDER BY ${_orderSql(sort, randomSeed, mostPlayed: mostPlayed)}$lim',
      vars: vars,
    );
  }

  /// The library songs whose main artist is [name], whatever the spelling in
  /// the tags (same artist key), by title.
  Future<List<Track>> tracksOfArtist(String name) async {
    final key = ArtistInfoRepository.keyOf(name);
    // A name of only symbols has an empty key: match the exact spelling.
    final spellings = key.isEmpty ? [name] : await spellingsOf(_db, key);
    if (spellings.isEmpty) return const [];
    return _db
        .customSelect(
          'SELECT ${lightTrackColumns(_db)} FROM tracks WHERE missing = 0 '
          'AND ignored = 0 AND ${libraryRowSql()} AND artist IN '
          '(${List.filled(spellings.length, '?').join(',')}) '
          'ORDER BY title COLLATE NOCASE',
          variables: [for (final s in spellings) Variable<String>(s)],
          readsFrom: {_db.tracks},
        )
        .map((r) => _db.tracks.map(r.data))
        .get();
  }

  /// The tables a rule reads: a write to any other must not redo its query.
  Set<TableInfo> _ruleTables(RuleExpr rules) {
    final f = fieldsOf(rules);
    return {
      _db.tracks,
      if (f.contains(RuleField.tag)) ...[_db.trackTags, _db.userTags],
      if (f.contains(RuleField.genre)) _db.trackGenres,
      if (f.contains(RuleField.bpm) || f.contains(RuleField.recordLabel))
        _db.trackEnrich,
      if (f.contains(RuleField.country)) _db.artistCountries,
      if (usesOfflineFlag(rules)) _db.offlineFiles,
      if (f.contains(RuleField.device)) ...[_db.deviceInventories, _db.deviceTracks],
    };
  }

  /// Tracks matching [rules] (the rule language of the search and of the smart
  /// playlists), kept up to date. «Added» terms count back from [now] at the
  /// time of the call.
  Stream<List<Track>> watchByRules(
    RuleExpr rules, {
    SortOption sort = SortOption.defaultOrder,
    int? limit,
    int? randomSeed,
    bool mostPlayed = false,
    DateTime? now,
  }) {
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    Stream<List<Track>> query(Map<String, List<String>> ca) {
      final q = _byRules(
        rules,
        sort,
        limit,
        randomSeed,
        nowMs,
        ca,
        mostPlayed: mostPlayed,
      );
      return _db
          .customSelect(q.sql, variables: q.vars, readsFrom: _ruleTables(rules))
          .watch()
          .map((rows) => [for (final r in rows) _db.tracks.map(r.data)]);
    }

    if (countriesOf(rules).isEmpty) return query(const {});
    // The country -> artists map depends on tracks and countries: the query is redone
    // at most every 300 ms after a change of either (only rules that use «nazionalita»).
    // The map is reused while artist_countries is untouched (`version`) and no new
    // artist arrived (a smaller set is covered): the key resolution is the costly part.
    ({int version, Set<String> artists, Map<String, List<String>> map})? cache;
    return _watchWithCountries(rules, (version) async {
      final artists = await distinctArtists(_db);
      final c = cache;
      if (c == null ||
          c.version != version ||
          !c.artists.containsAll(artists)) {
        final map = await countryArtistsOf(_db, rules, artists: artists);
        cache = (version: version, artists: artists, map: map);
      }
      final ca = cache!.map;
      final q = _byRules(
        rules,
        sort,
        limit,
        randomSeed,
        nowMs,
        ca,
        mostPlayed: mostPlayed,
      );
      final rows = await _db.customSelect(q.sql, variables: q.vars).get();
      return [for (final r in rows) _db.tracks.map(r.data)];
    });
  }

  /// The first [limit] tracks of a rule, once: the editor's preview. Same filter, order and
  /// limit as [watchByRules]. With [cards] (the complete cards of an «Almeno una» rule) each row
  /// also tells which cards it satisfies.
  Future<List<RulePreviewRow>> previewByRules(
    RuleExpr rules, {
    SortOption sort = SortOption.defaultOrder,
    int limit = 30,
    int? randomSeed,
    bool mostPlayed = false,
    List<RuleExpr> cards = const [],
    DateTime? now,
  }) async {
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final q = _byRules(rules, sort, limit, randomSeed, nowMs, await countryArtistsOf(_db, rules),
        mostPlayed: mostPlayed, cards: cards);
    final rows = await _db.customSelect(q.sql, variables: q.vars, readsFrom: _ruleTables(rules)).get();
    return [
      for (final r in rows)
        (
          track: _db.tracks.map(r.data),
          cards: [for (var i = 0; i < cards.length; i++) if (r.read<int>('card_$i') == 1) i],
        ),
    ];
  }

  Stream<List<Track>> _watchWithCountries(
    RuleExpr rules,
    Future<List<Track>> Function(int countriesVersion) run,
  ) {
    late final StreamController<List<Track>> c;
    StreamSubscription<Set<TableUpdate>>? sub;
    Timer? debounce;
    var gen = 0;
    var countriesVersion = 0; // bumped by every write on artist_countries
    Future<void> refresh() async {
      final mine = ++gen;
      try {
        final r = await run(countriesVersion);
        if (mine == gen && !c.isClosed) {
          c.add(r); // only the latest answer counts
        }
      } catch (e, st) {
        if (!c.isClosed) c.addError(e, st);
      }
    }

    c = StreamController<List<Track>>(
      onListen: () {
        refresh();
        sub = _db
            .tableUpdates(TableUpdateQuery.onAllTables(_ruleTables(rules)))
            .listen((u) {
              if (u.any(
                (t) => t.table == _db.artistCountries.actualTableName,
              )) {
                countriesVersion++;
              }
              // not restarted by later events: a steady stream of writes still re-runs every 300 ms
              debounce ??= Timer(const Duration(milliseconds: 300), () {
                debounce = null;
                refresh();
              });
            });
      },
      onCancel: () async {
        gen++;
        debounce?.cancel();
        await sub?.cancel();
      },
    );
    return c.stream;
  }

  /// How many tracks match (for the «37 brani» of the editor).
  Future<int> countByRules(RuleExpr rules, {DateTime? now}) async {
    final q = toSql(
      rules,
      nowMs: (now ?? DateTime.now()).millisecondsSinceEpoch,
      countryArtists: await countryArtistsOf(_db, rules),
    );
    final rows = await _db
        .customSelect(
          'SELECT COUNT(*) AS n FROM tracks WHERE ${q.where}',
          variables: q.vars,
          readsFrom: _ruleTables(rules),
        )
        .get();
    return rows.single.read<int>('n');
  }

  Future<Track?> getById(int id) =>
      (_db.select(_db.tracks)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// The visible tracks of the albums [keys], album by album, in album order.
  Future<List<Track>> tracksOfAlbums(Iterable<String> keys) async {
    final list = keys.toList();
    final rows = await _db.transaction(() => inChunks(
      list.toSet().toList(),
      (c) => (_db.select(_db.tracks)
            ..where((t) => t.albumKey.isIn(c) & t.missing.equals(false) & t.ignored.equals(false) & isLibraryRow(t))
            ..orderBy([(t) => OrderingTerm.asc(t.discNumber), (t) => OrderingTerm.asc(t.trackNumber)]))
          .get(),
    ));
    final byAlbum = <String, List<Track>>{};
    for (final t in rows) {
      (byAlbum[t.albumKey] ??= []).add(t);
    }
    return [for (final k in list) ...?byAlbum[k]];
  }

  /// [getByIds] as list rows (without the long texts): for the play queue.
  Future<List<Track>> getByIdsLight(List<int> ids) async {
    if (ids.isEmpty) return const [];
    final rows = await inChunks(
      ids,
      (c) => lightSelect(_db, _db.select(_db.tracks)..where((t) => t.id.isIn(c))).get(),
    );
    final byId = {for (final r in rows) r.id: r};
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
  }

  Future<List<Track>> getByIds(List<int> ids) async {
    if (ids.isEmpty) return const [];
    final rows = await inChunks(
      ids,
      (c) => (_db.select(_db.tracks)..where((t) => t.id.isIn(c))).get(),
    );
    final byId = {for (final r in rows) r.id: r};
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
  }

  /// Tracks kept out of the statistics (D-1047), by title.
  Stream<List<Track>> watchExcludedFromStats() =>
      (_db.select(_db.tracks)
            ..where((t) => t.excludeFromStats.equals(true))
            ..orderBy([(t) => OrderingTerm(expression: t.title.collate(Collate.noCase))]))
          .watch();

  Stream<List<Track>> watchIgnored() =>
      (_db.select(_db.tracks)
            ..where(
              (t) => t.ignored.equals(true) & t.kind.isNotValue(kStreamKind),
            )
            ..orderBy([
              (t) => OrderingTerm(expression: t.title.collate(Collate.noCase)),
            ]))
          .watch();

  /// The music added last, newest first (the empty player offers them).
  Stream<List<Track>> watchRecentlyAdded({int limit = 24}) => lightSelect(
    _db,
    _db.select(_db.tracks)
      ..where(
        (t) =>
            t.missing.equals(false) &
            t.ignored.equals(false) &
            isLibraryRow(t),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.addedAt),
        (t) => OrderingTerm.desc(t.id),
      ])
      ..limit(limit),
  ).watch();

  /// Tracks and podcast episodes left in the middle, newest first (the Home
  /// «Riprendi» rows). Kind 2 (stream shadow rows) stays out.
  Stream<List<Track>> watchResumable({int limit = 3}) =>
      (_db.select(_db.tracks)
            ..where(
              (t) =>
                  t.resumePositionMs.isNotNull() &
                  t.missing.equals(false) &
                  t.ignored.equals(false) &
                  t.kind.isIn(const [kMusicKind, kEpisodeKind]) &
                  // Marked as heard by hand: nothing left to resume.
                  notExistsQuery(
                    _db.select(_db.podcastEpisodes)..where(
                      (e) => e.trackId.equalsExp(t.id) & e.played.equals(true),
                    ),
                  ),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)])
            ..limit(limit))
          .watch();

  Stream<List<Track>> watchMissing() => // hidden rows (hidden_by_folder) are not lost files
      (_db.select(_db.tracks)
            ..where(
              (t) =>
                  t.missing.equals(true) &
                  t.hiddenByFolder.equals(false) &
                  t.ignored.equals(false) &
                  t.kind.equals(kMusicKind), // a held episode with no address is not a lost file to «forget»
            )
            ..orderBy([(t) => OrderingTerm.asc(t.path)]))
          .watch();

  /// Id, title, artist and length of every available track, for matching an
  /// imported playlist against the library without loading whole rows.
  Future<List<LibraryEntryLite>> liteEntries() async {
    // Plain SQL: the typed query API costs ~15 µs per row, which is most of
    // the time at 50 000 tracks.
    final rows = await _db
        .customSelect(
          'SELECT id, title, artist, duration_ms, path FROM tracks '
          'WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()}',
          readsFrom: {_db.tracks},
        )
        .get();
    return [
      for (final r in rows)
        LibraryEntryLite(
          id: r.data['id']! as int,
          title: (r.data['title'] as String?) ?? '',
          artist: r.data['artist'] as String?,
          durationMs: (r.data['duration_ms'] as int?) ?? 0,
          path: r.data['path'] as String?,
        ),
    ];
  }

  /// The ids of the rows at [paths], one read per chunk; a path with no row is left out.
  Future<Map<String, int>> idsForPaths(List<String> paths) async => {
        for (final r in await inChunks(paths, (c) => lightSelect(_db, _db.select(_db.tracks)..where((r) => r.path.isIn(c))).get())) r.path: r.id,
      };

  Future<int?> idForPath(String path) async => (await idsForPaths([path]))[path];

  Stream<Track?> watchById(int id) => (_db.select(
    _db.tracks,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  /// Ids of every row of `tracks`, whatever its kind.
  Future<Set<int>> allIds() async {
    final rows = await (_db.selectOnly(
      _db.tracks,
    )..addColumns([_db.tracks.id])).get();
    return {for (final r in rows) r.read(_db.tracks.id)!};
  }

  /// Any track row at all (library or streamed).
  Future<bool> hasAny() async => (await (_db.select(_db.tracks)..limit(1)).get()).isNotEmpty;

  /// How many music tracks there are (podcast episodes are not counted).
  Future<int> countAll() async {
    final c = _db.tracks.id.count();
    final row =
        await (_db.selectOnly(_db.tracks)
              ..addColumns([c])
              ..where(isLibraryRow(_db.tracks)))
            .getSingle();
    return row.read(c) ?? 0;
  }

  /// Live [countAll].
  Stream<int> watchCount({bool favoritesOnly = false}) {
    final c = _db.tracks.id.count();
    return (_db.selectOnly(_db.tracks)
          ..addColumns([c])
          ..where(
            isLibraryRow(_db.tracks) &
                _db.tracks.missing.equals(false) &
                _db.tracks.ignored.equals(false) &
                (favoritesOnly
                    ? _db.tracks.isFavorite.equals(true)
                    : const Constant(true)),
          ))
        .watchSingle()
        .map((r) => r.read(c) ?? 0);
  }

  /// The one definition of «how many tracks» (F-728, F-1405): the library rows whose file is there, split into
  /// the ones listed ([visible], with their [durationMs]) and the ones the user hid ([hidden]).
  Stream<LibraryCounts> watchCounts() => _db
      .customSelect(
        'SELECT COALESCE(SUM(ignored = 0), 0) AS visible, COALESCE(SUM(ignored = 1), 0) AS hidden, '
        'COALESCE(SUM(CASE WHEN ignored = 0 THEN ${playedDurationSql()} END), 0) AS ms '
        'FROM tracks WHERE missing = 0 AND ${libraryRowSql()}',
        readsFrom: {_db.tracks},
      )
      .watchSingle()
      .map((r) => (visible: r.read<int>('visible'), hidden: r.read<int>('hidden'), durationMs: r.read<int>('ms')));

  static String _escapeLike(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');
}
