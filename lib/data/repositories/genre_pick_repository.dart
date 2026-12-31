import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show mapEquals;

import '../../core/artist_key.dart';
import '../../core/genres/genre_pick.dart';
import '../../core/genres/genre_table.dart';
import '../db/app_database.dart';
import '../db/chunked.dart';
import 'light_tracks.dart';
import '../sort_spec.dart';
import 'track_kinds.dart';
import 'track_order_sql.dart';

/// A genre of the library with its styles, biggest first; [id] null = songs without a genre.
typedef GenreCount = ({String? id, int count, String? coverKey, List<({String id, int count})> styles});

/// A song's computed genre and style (after the merges) with the user's own names for them.
typedef ShownGenre = ({String genre, String? style, String? genreName, String? styleName});

/// What one song shows. [byHand]: chosen by the user.
typedef TrackGenrePick = ({String? genre, String? style, bool byHand});

const _manual = GenrePickRepository.byHandSource;

/// Artists of compilations: their labels say nothing about a song.
const _variousArtists = {
  '', 'various artists', 'artisti vari', 'various', 'aa vv', 'vv aa', 'va', 'v a', 'unknown artist',
  'artista sconosciuto', 'sconosciuto',
};

/// Computed genres, raw online labels and the user's choices (v33, phase 273).
class GenrePickRepository {
  GenrePickRepository(this._db);

  final AppDatabase _db;

  /// `genre_picks.source` of a choice made by hand.
  static const byHandSource = 2;

  static String trackScope(int trackId) => 't:$trackId';
  static String albumScope(String albumKey) => 'al:$albumKey';
  static String artistScope(String artist) => 'ar:${artistKey(artist)}';

  /// The whole credit («Earth, Wind & Fire»), not cut to its first name; the same as [artistScope] for one name.
  static String creditScope(String? credit) => 'ar:${matchKey(credit ?? '')}';

  /// Compilation artist keys, whose labels say nothing about a song.
  static bool isVariousArtists(String key) => _variousArtists.contains(key);

  /// The day [source] was asked about [scopeKey] (the mark `genre_enricher.dart` writes), null if never.
  Future<int?> askedDay(String scopeKey, GenreSource source) async {
    final mark = await _mark(scopeKey, source);
    return mark?.weight.abs();
  }

  /// Asked, and no artist of that name was there (a positive mark).
  Future<bool> notFound(String scopeKey, GenreSource source) async =>
      ((await _mark(scopeKey, source))?.weight ?? 0) > 0;

  Future<GenreLabelRow?> _mark(String scopeKey, GenreSource source) => (_db.select(_db.genreLabels)
        ..where((l) => l.scopeKey.equals(scopeKey) & l.source.equals(source.index) & l.label.equals('')))
      .getSingleOrNull();

  /// A new Discogs key: every song goes through the genre part again (MusicBrainz, already marked, is not asked).
  Future<void> reaskSongs() => (_db.delete(_db.genreLabels)
        ..where((l) => l.source.equals(GenreSource.file.index) & l.label.equals('') & l.scopeKey.like('t:%')))
      .go();

  /// «Ricontrolla i generi»: every mark goes (songs, albums, artists); the labels stay until replaced.
  Future<void> reaskAll() => (_db.delete(_db.genreLabels)..where((l) => l.label.equals(''))).go();

  /// Their title, artist or album changed: what was found online for the old ones goes, with the marks that
  /// said it was asked, so the next pass asks again. A choice made by hand stays.
  Future<void> forgetSongs(List<int> ids) async {
    for (final chunk in chunked(ids)) {
      await (_db.delete(_db.genreLabels)..where((l) => l.scopeKey.isIn([for (final id in chunk) trackScope(id)]))).go();
      await (_db.update(_db.genrePicks)..where((p) => p.trackId.isIn(chunk)))
          .write(const GenrePicksCompanion(tableVersion: Value(0)));
    }
  }

  /// Computes the songs that have no genre yet or a stale one, [block] per transaction; returns how many.
  /// Stopped or killed, the next call carries on.
  Future<int> refresh({int block = 200, bool Function()? cancelled}) async {
    var done = 0, after = 0;
    while (!(cancelled?.call() ?? false)) {
      final ids = await _db.transaction(() => _computeBlock(after, block));
      if (ids.isEmpty) break;
      done += ids.length;
      after = ids.last;
    }
    return done;
  }

  /// Songs never computed (by the index on `kind`, no walk of the long rows) and stale ones (by the index on
  /// `table_version`): this runs after every write, mostly to find nothing.
  static const _staleIds =
      // Materialized, or the planner scans genre_picks in id order to merge the three parts.
      'WITH stale(id) AS MATERIALIZED (SELECT id FROM tracks INDEXED BY tracks_kind WHERE kind IN ($kMusicKind, $kStreamKind) AND id > ?1 '
      'AND id NOT IN (SELECT track_id FROM genre_picks) '
      'UNION ALL SELECT track_id FROM genre_picks WHERE table_version < ?2 AND +track_id > ?1 '
      'UNION ALL SELECT track_id FROM genre_picks WHERE table_version > ?2 AND +track_id > ?1 '
      ') SELECT id FROM stale ORDER BY id LIMIT ?3';

  Future<List<int>> _computeBlock(int after, int block) async {
    final stale = await _db
        .customSelect(
          _staleIds,
          variables: [Variable<int>(after), const Variable<int>(kGenreTableVersion), Variable<int>(block)],
        )
        .get();
    if (stale.isEmpty) return const [];
    final ids = [for (final r in stale) r.read<int>('id')];
    final rows = await _db
        .customSelect(
          'SELECT t.id, t.genre, t.artist, t.album, t.album_artist, t.album_key, '
          'p.source, p.genre AS pg, p.style AS ps FROM tracks t LEFT JOIN genre_picks p ON p.track_id = t.id '
          'WHERE t.id IN (${List.filled(ids.length, '?').join(',')})',
          variables: [for (final id in ids) Variable<int>(id)],
        )
        .get();
    final artists = {for (final r in rows) r.read<int>('id'): artistKey(r.readNullable<String>('artist'))};

    final tags = <int, List<String>>{};
    final listed = await (_db.select(_db.trackGenres)
          ..where((g) => g.trackId.isIn(ids))
          ..orderBy([(g) => OrderingTerm.asc(g.position)]))
        .get();
    for (final g in listed) {
      (tags[g.trackId] ??= []).add(g.genre);
    }

    final credits = {for (final r in rows) r.read<int>('id'): creditScope(r.readNullable<String>('artist'))};
    final scopes = {
      for (final r in rows) ...[
        credits[r.read<int>('id')]!,
        trackScope(r.read<int>('id')),
        albumScope(r.read<String>('album_key')),
        'ar:${artists[r.read<int>('id')]}',
      ],
    };
    final online = <String, List<GenreLabel>>{};
    for (final chunk in chunked(scopes.toList())) {
      final found = _db.select(_db.genreLabels)
        ..where((l) => l.scopeKey.isIn(chunk) & l.source.isSmallerThanValue(GenreSource.values.length))
        ..orderBy([(l) => OrderingTerm.asc(l.source), (l) => OrderingTerm.asc(l.label)]);
      for (final l in await found.get()) {
        final level = l.scopeKey.startsWith('t:')
            ? GenreLevel.song
            : l.scopeKey.startsWith('al:')
                ? GenreLevel.album
                : GenreLevel.artist;
        (online[l.scopeKey] ??= []).add(GenreLabel(l.label, GenreSource.values[l.source], level, l.weight));
      }
    }

    final into = await _merges();
    final picks = <GenrePicksCompanion>[];
    for (final r in rows) {
      final id = r.read<int>('id');
      final artist = artists[id]!;
      var source = r.readNullable<int>('source');
      var genre = r.readNullable<String>('pg'), style = r.readNullable<String>('ps');
      if (source != _manual) {
        // A compilation's album styles are not those of each of its songs.
        final albumArtist = r.readNullable<String>('album_artist') ?? '';
        final ownAlbum = (r.readNullable<String>('album') ?? '').isNotEmpty &&
            (albumArtist.isEmpty || !isVariousArtists(artistKey(albumArtist)));
        final first = r.readNullable<String>('genre');
        // The first name speaks only when the whole credit was asked and no artist is called so.
        var byArtist = online[credits[id]];
        if (credits[id] != 'ar:$artist' && (byArtist?.any((l) => l.name.isEmpty && l.weight > 0) ?? false)) {
          byArtist = online['ar:$artist'];
        }
        final pick = pickGenre([
          for (final name in {?first, ...?tags[id]}) GenreLabel(name, GenreSource.file, GenreLevel.file),
          ...?online[trackScope(id)],
          if (ownAlbum) ...?online[albumScope(r.read<String>('album_key'))],
          if (!_variousArtists.contains(artist)) ...?byArtist?.where((l) => l.name.isNotEmpty),
        ]);
        genre = pick.genre;
        style = pick.style;
        source = (pick.label?.source ?? GenreSource.file) == GenreSource.file ? 0 : 1;
      }
      picks.add(_row(id, genre, style, source!, artist, into));
    }
    await _db.batch((b) => b.insertAllOnConflictUpdate(_db.genrePicks, picks));
    return ids;
  }

  GenrePicksCompanion _row(int id, String? genre, String? style, int source, String artist, Map<String, String> into) {
    final shown = mergedGenre(genre, style, into);
    return GenrePicksCompanion.insert(
      trackId: Value(id),
      genre: Value(genre),
      style: Value(style),
      shownGenre: Value(shown?.genre),
      shownStyle: Value(shown?.style),
      source: source,
      tableVersion: kGenreTableVersion,
      artistKey: artist,
    );
  }

  /// Replaces the labels [source] gave for [scopeKey] ([trackScope], [albumScope], [artistScope]) and marks
  /// the songs they speak of; [refresh] then computes them. Only a mark (label '': asked, nothing found) never
  /// takes away the labels already there.
  Future<void> saveLabels(String scopeKey, GenreSource source, Map<String, int> labels) => _db.transaction(() async {
    final old = _db.select(_db.genreLabels)
      ..where((l) => l.scopeKey.equals(scopeKey) & l.source.equals(source.index) & l.label.equals('').not())
      ..limit(1);
    final kept = labels.length == 1 && labels.containsKey('') && (await old.get()).isNotEmpty;
    // Labels kept: the artist was found before, so the mark must not say «no artist of that name».
    if (kept) labels = {'': -labels['']!.abs()};
    await (_db.delete(_db.genreLabels)
          ..where((l) => l.scopeKey.equals(scopeKey) & l.source.equals(source.index) &
              (kept ? l.label.equals('') : const Constant(true))))
        .go();
    await _db.batch(
      (b) => b.insertAll(_db.genreLabels, [
        for (final e in labels.entries)
          GenreLabelsCompanion.insert(scopeKey: scopeKey, source: source.index, label: e.key, weight: e.value),
      ]),
    );
    final key = scopeKey.substring(scopeKey.indexOf(':') + 1);
    final where = scopeKey.startsWith('t:')
        ? 'track_id = CAST(?1 AS INTEGER)'
        : scopeKey.startsWith('al:')
            ? 'track_id IN (SELECT id FROM tracks WHERE album_key = ?1)'
            : null;
    // An artist scope may be a whole credit: its songs carry the first name, a leading run of its words.
    final words = key.split(' ');
    final keys = where != null ? [key] : [for (var i = 1; i <= words.length; i++) words.take(i).join(' ')];
    await _db.customUpdate(
      'UPDATE genre_picks SET table_version = 0 WHERE ${where ?? 'artist_key IN (${List.filled(keys.length, '?').join(',')})'}',
      variables: [for (final k in keys) Variable<String>(k)],
      updates: {_db.genrePicks},
    );
  });

  /// The user's choice for [trackIds]: it wins over every source and table change.
  Future<void> setManual(List<int> trackIds, String genre, [String? style]) => _db.transaction(() async {
    final into = await _merges();
    final own = style;
    if (own != null && own.contains('.u:')) style = await _knownStyle(own);
    final tracks = await inChunks(
      trackIds,
      (c) => (_db.selectOnly(_db.tracks)
            ..addColumns([_db.tracks.id, _db.tracks.artist])
            ..where(_db.tracks.id.isIn(c)))
          .get(),
    );
    await _db.batch(
      (b) => b.insertAllOnConflictUpdate(_db.genrePicks, [
        for (final t in tracks)
          _row(t.read(_db.tracks.id)!, genre, style, _manual, artistKey(t.read(_db.tracks.artist)), into),
      ]),
    );
  });

  /// The user's own style already there under the same name, case and spaces aside; else [id].
  Future<String> _knownStyle(String id) async {
    final key = genreKey(styleName(id));
    if (key.isEmpty) return id;
    final own = await _db
        .customSelect(
          'SELECT DISTINCT style FROM genre_picks WHERE style LIKE ?1',
          variables: [Variable<String>('${genreOfStyle(id)}.u:%')],
        )
        .get();
    return own.map((r) => r.read<String>('style')).where((s) => genreKey(styleName(s)) == key).firstOrNull ?? id;
  }

  /// «Torna alla scelta automatica».
  Future<void> clearManual(List<int> trackIds) async {
    for (final chunk in chunked(trackIds)) {
      await (_db.update(_db.genrePicks)..where((p) => p.trackId.isIn(chunk)))
          .write(const GenrePicksCompanion(source: Value(0), tableVersion: Value(0)));
    }
    await refresh();
  }

  Future<TrackGenrePick?> pickOf(int trackId) async {
    final p = await (_db.select(_db.genrePicks)..where((p) => p.trackId.equals(trackId))).getSingleOrNull();
    return p == null ? null : (genre: p.shownGenre, style: p.shownStyle, byHand: p.source == _manual);
  }

  Selectable<QueryRow> _shownQuery(String where, [List<Variable> vars = const []]) => _db.customSelect(
    'SELECT p.track_id, p.shown_genre AS g, p.shown_style AS s, rg.name AS gn, rs.name AS sn FROM genre_picks p '
    'LEFT JOIN genre_rules rg ON rg.id = p.shown_genre LEFT JOIN genre_rules rs ON rs.id = p.shown_style '
    'WHERE p.shown_genre IS NOT NULL$where',
    variables: vars,
    readsFrom: {_db.genrePicks, _db.genreRules},
  );

  static Map<int, ShownGenre> _shown(List<QueryRow> rows) => {
    for (final r in rows)
      r.read<int>('track_id'): (
        genre: r.read<String>('g'),
        style: r.readNullable<String>('s'),
        genreName: r.readNullable<String>('gn'),
        styleName: r.readNullable<String>('sn'),
      ),
  };

  /// The computed genre of [ids] (all songs when null), by track id; a song without one is absent.
  Future<Map<int, ShownGenre>> shownGenres([List<int>? ids]) async {
    if (ids == null) return _shown(await _shownQuery('').get());
    return {
      for (final chunk in chunked(ids))
        ..._shown(
          await _shownQuery(
            ' AND p.track_id IN (${List.filled(chunk.length, '?').join(',')})',
            [for (final id in chunk) Variable<int>(id)],
          ).get(),
        ),
    };
  }

  /// Sent only when a name changes: the genre pass writes picks for hours, and each event rebuilds the search.
  Stream<Map<int, ShownGenre>> watchShownGenres() => _shownQuery('').watch().map(_shown).distinct(mapEquals);

  /// Renames and merges, by genre or style id.
  Stream<Map<String, GenreRule>> watchRules() =>
      _db.select(_db.genreRules).watch().map((rows) => {for (final r in rows) r.id: r});

  Future<Map<String, String>> _merges() async => {
    for (final r in await _db.select(_db.genreRules).get()) r.id: ?r.mergedInto,
  };

  /// Null or empty [name] gives back the table's own name.
  Future<void> rename(String id, String? name) {
    final clean = (name?.trim().isEmpty ?? true) ? null : name!.trim();
    return _editRule(id, (r) => GenreRule(id: id, name: clean, mergedInto: r?.mergedInto));
  }

  /// [from] and its songs, the ones still to come too, show as [to]. False when it would make a loop or put a
  /// genre inside a style.
  Future<bool> merge(String from, String to) => _db.transaction(() async {
    if (!canMergeGenre(from, to, await _merges())) return false;
    await _editRule(from, (r) => GenreRule(id: from, name: r?.name, mergedInto: to));
    return true;
  });

  /// Undoes [merge].
  Future<void> unmerge(String from) => _editRule(from, (r) => GenreRule(id: from, name: r?.name));

  Future<void> _editRule(String id, GenreRule Function(GenreRule?) edit) => _db.transaction(() async {
    final old = await (_db.select(_db.genreRules)..where((r) => r.id.equals(id))).getSingleOrNull();
    final rule = edit(old);
    if (rule.name == null && rule.mergedInto == null) {
      await (_db.delete(_db.genreRules)..where((r) => r.id.equals(id))).go();
    } else {
      // As a companion: a null name or target must overwrite the old one, not be left out.
      await _db.into(_db.genreRules).insertOnConflictUpdate(rule.toCompanion(false));
    }
    if (rule.mergedInto != old?.mergedInto) await _applyMerges();
  });

  /// One update per computed pair: a few dozen, whatever the library's size.
  Future<void> _applyMerges() async {
    final into = await _merges();
    final pairs = await _db.customSelect('SELECT DISTINCT genre, style FROM genre_picks WHERE genre IS NOT NULL').get();
    for (final p in pairs) {
      final genre = p.read<String>('genre'), style = p.readNullable<String>('style');
      final shown = mergedGenre(genre, style, into)!;
      await _db.customUpdate(
        'UPDATE genre_picks SET shown_genre = ?1, shown_style = ?2 WHERE genre = ?3 AND style IS ?4',
        variables: [
          Variable<String>(shown.genre),
          Variable<String>(shown.style),
          Variable<String>(genre),
          Variable<String>(style),
        ],
        updates: {_db.genrePicks},
      );
    }
  }

  /// The list of Libreria › Generi in one query, biggest first, «without genre» last.
  Stream<List<GenreCount>> watchGenres() => _db
      .customSelect(
        'SELECT p.shown_genre AS g, p.shown_style AS s, COUNT(*) AS n, MAX(t.cover_key) AS c '
        'FROM tracks t LEFT JOIN genre_picks p ON p.track_id = t.id '
        'WHERE t.missing = 0 AND t.ignored = 0 AND ${libraryRowSql('t')} GROUP BY g, s ORDER BY n DESC, g, s',
        readsFrom: {_db.tracks, _db.genrePicks},
      )
      .watch()
      .map((rows) {
        final counts = <String?, int>{};
        final covers = <String?, String?>{};
        final styles = <String?, List<({String id, int count})>>{};
        for (final r in rows) {
          final g = r.readNullable<String>('g'), s = r.readNullable<String>('s');
          final n = r.read<int>('n');
          counts.update(g, (v) => v + n, ifAbsent: () => n);
          covers[g] ??= r.readNullable<String>('c');
          final list = styles[g] ??= [];
          if (s != null) list.add((id: s, count: n));
        }
        final ids = counts.keys.toList()
          ..sort((a, b) {
            if (a == null || b == null) return a == null ? 1 : -1;
            final c = counts[b]!.compareTo(counts[a]!);
            return c != 0 ? c : (genreOrder[a] ?? 0).compareTo(genreOrder[b] ?? 0);
          });
        return [for (final g in ids) (id: g, count: counts[g]!, coverKey: covers[g], styles: styles[g]!)];
      });

  /// The songs of [genre] (null = without genre): all, those of [style], or, with [notStyles] («Altro»),
  /// those of none of them. [sort] «Predefinito»: artist, album, disc order.
  Stream<List<Track>> watchSongs(
    String? genre, {
    String? style,
    List<String>? notStyles,
    SortSpec sort = SortSpec.personal,
  }) {
    final order = sort.key == SortKey.personal
        ? 'artist COLLATE NOCASE, album COLLATE NOCASE, disc_number, track_number, title COLLATE NOCASE'
        : trackOrderSql(sort, null);
    final inGenre = genre == null
        ? 'id NOT IN (SELECT track_id FROM genre_picks WHERE shown_genre IS NOT NULL)'
        : 'id IN (SELECT track_id FROM genre_picks WHERE shown_genre = ?'
            '${style == null ? '' : ' AND shown_style = ?'}'
            '${notStyles == null ? '' : " AND COALESCE(shown_style, '') NOT IN (${List.filled(notStyles.length, '?').join(',')})"})';
    return _db
        .customSelect(
          'SELECT ${lightTrackColumns(_db)} FROM tracks WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} '
          'AND $inGenre ORDER BY $order',
          variables: [
            if (genre != null) ...[
              Variable<String>(genre),
              if (style != null) Variable<String>(style),
              for (final s in notStyles ?? const <String>[]) Variable<String>(s),
            ],
          ],
          readsFrom: {_db.tracks, _db.genrePicks},
        )
        .watch()
        .map((rows) => [for (final r in rows) _db.tracks.map(r.data)]);
  }
}
