import 'dart:async';

import 'package:drift/drift.dart';

import '../db/app_database.dart';
import 'library_queries.dart' show albumCoverSql;
import 'stats_models.dart';
import 'track_kinds.dart';
import '../../core/app_log.dart';
import '../../core/artist_key.dart';
import '../../core/clock.dart';

export 'stats_models.dart';

final _listenKinds = listenKinds.join(',');

/// The artist key in SQL. The characters are those of Dart's `trim()`
/// ([_artistKey]); SQLite's own takes spaces only.
const _artistKeySql =
    'lower(trim(artist, char(9,10,11,12,13,32,133,160,5760,8192,8193,8194,8195,'
    '8196,8197,8198,8199,8200,8201,8202,8232,8233,8239,8287,12288,65279)))';

/// [StatsQueries.listensSince]. `CROSS JOIN` fixes the order: the period first
/// through `plays_at`; left to itself the planner starts from `tracks`.
final listensSinceSql =
    'SELECT p.track_id AS id, p.played_at AS at FROM plays p '
    'CROSS JOIN tracks t ON t.id = p.track_id '
    'WHERE p.played_at >= ? AND ${libraryRowSql('t')} AND t.missing = 0 AND t.ignored = 0';

/// Aggregates over the listening history (`plays`), all in SQL. Artists and
/// albums are grouped as the library does: by the lower-cased trimmed artist
/// and by `albumKey`, not by the raw tag text.
class StatsQueries {
  StatsQueries(this._db);

  final AppDatabase _db;

  Future<List<QueryRow>> _q(String sql, List<Variable> vars) => _db
      .customSelect(sql, variables: vars, readsFrom: {_db.plays, _db.tracks})
      .get();

  /// Public for the test of its error path. [compute] once, then again after every change to `plays` or `tracks`.
  /// Updates that arrive while it runs collapse into one more run (no timers).
  Stream<T> watchRecomputed<T>(Future<T> Function() compute) {
    late final StreamController<T> out;
    StreamSubscription<Object?>? sub;
    var running = false, dirty = false;
    Future<void> run() async {
      if (running) {
        dirty = true;
        return;
      }
      running = true;
      try {
        do {
          dirty = false;
          // An error is reported but must not drop an update that arrived during the run.
          try {
            final v = await compute();
            if (!out.isClosed) out.add(v);
          } catch (e, st) {
            AppLog.e('stats: recompute failed', e, st);
            if (!out.isClosed) out.addError(e, st);
          }
        } while (dirty && !out.isClosed);
      } finally {
        running = false;
      }
    }

    out = StreamController<T>(
      onListen: () {
        sub = _db
            .tableUpdates(TableUpdateQuery.onAllTables([_db.plays, _db.tracks]))
            .listen((_) => run());
        run();
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }

  /// The stats of [p], computed again whenever the history or a track changes.
  Stream<PeriodStats> watchPeriod(StatsPeriod p) =>
      watchRecomputed(() => period(p));

  Stream<int> watchPlaysIn(StatsPeriod p) => watchRecomputed(() => playsIn(p));

  Future<int> playsIn(StatsPeriod p) async {
    final r = await _q(
      'SELECT COUNT(*) AS n FROM plays p JOIN tracks t ON t.id = p.track_id '
      'WHERE p.played_at >= ? AND p.played_at < ? AND ${statsIncludedSql('t')}',
      [Variable.withInt(p.startMs), Variable.withInt(p.endMs)],
    );
    return r.single.read<int>('n');
  }

  /// The artist keys of the whole library, as the rankings write them.
  Future<Set<String>> artistKeys() async => {
    for (final r in await _q(
      'SELECT DISTINCT $_artistKeySql AS k FROM tracks WHERE artist IS NOT NULL',
      const [],
    ))
      r.read<String>('k'),
  };

  Future<PeriodStats> period(StatsPeriod p, {int top = 10}) async {
    final range = [Variable.withInt(p.startMs), Variable.withInt(p.endMs)];
    const where = 'p.played_at >= ? AND p.played_at < ?';

    // One pass over the listens, grouped by track (at most one row per track
    // of the library); rankings are worked out from those rows. Joining 100 000
    // listens to their tracks for each ranking was the slow part, and only the
    // columns the rankings need are read.
    final perTrack = await _q(
      'SELECT t.id AS id, t.artist AS artist, t.album AS album, '
      't.album_key AS album_key, a.n AS n, a.ms AS ms '
      'FROM (SELECT p.track_id AS tid, COUNT(*) AS n, SUM(p.ms_played) AS ms '
      // A year is most of the table: read it in track order straight from the
      // covering index. A month is better served by the range on `played_at`.
      'FROM plays p ${p.isYear ? 'INDEXED BY plays_track ' : ''}'
      'WHERE $where GROUP BY p.track_id) a '
      'JOIN tracks t ON t.id = a.tid WHERE ${statsIncludedSql('t')}',
      range,
    );
    // One pass over the rows (raw maps: this loop runs once per track of the
    // library). The best [top] tracks are kept in a short sorted list.
    var plays = 0, playedMs = 0;
    final best = <({int id, int n, int ms})>[];
    int cmp(({int id, int n, int ms}) a, ({int id, int n, int ms}) b) {
      final c = b.n.compareTo(a.n);
      if (c != 0) return c;
      final m = b.ms.compareTo(a.ms);
      return m != 0 ? m : a.id.compareTo(b.id);
    }

    final artistGroups = <String, ({int n, int ms, int tracks, String? name})>{};
    final albumGroups =
        <String, ({int n, int ms, int tracks, String? name, String? artist})>{};
    for (final r in perTrack) {
      final d = r.data;
      final n = d['n']! as int;
      final ms = (d['ms'] as int?) ?? 0;
      plays += n;
      playedMs += ms;
      final entry = (id: d['id']! as int, n: n, ms: ms);
      if (best.length < top || cmp(entry, best.last) < 0) {
        var at = best.length;
        while (at > 0 && cmp(entry, best[at - 1]) < 0) {
          at--;
        }
        best.insert(at, entry);
        if (best.length > top) best.removeLast();
      }
      final artist = d['artist'] as String?;
      final key = _artistKey(artist);
      if (key.isNotEmpty) {
        final cur = artistGroups[key];
        artistGroups[key] = (
          n: (cur?.n ?? 0) + n,
          ms: (cur?.ms ?? 0) + ms,
          tracks: (cur?.tracks ?? 0) + 1,
          name: _minText(cur?.name, artist),
        );
      }
      final album = d['album'] as String?;
      if (album != null) {
        final k = d['album_key']! as String;
        final cur = albumGroups[k];
        albumGroups[k] = (
          n: (cur?.n ?? 0) + n,
          ms: (cur?.ms ?? 0) + ms,
          tracks: (cur?.tracks ?? 0) + 1,
          name: _minText(cur?.name, album),
          artist: _minText(cur?.artist, artist),
        );
      }
    }
    if (plays == 0) {
      return PeriodStats(
        period: p,
        plays: 0,
        playedMs: 0,
        distinctTracks: 0,
        topTracks: const [],
        topArtists: const [],
        topAlbums: const [],
        msPerBucket: List.filled(p.bucketStarts.length, 0),
        perHour: List.filled(24, 0),
      );
    }

    // Tracks: by listens, then time, then the order they were added.
    final tracks = best;
    final topIds = [for (final t in tracks.take(top)) t.id];
    final info = {
      for (final r in await _q(
        'SELECT id, title, artist, cover_key, missing, ignored FROM tracks WHERE id IN '
        '(${List.filled(topIds.length, '?').join(',')})',
        [for (final id in topIds) Variable.withInt(id)],
      ))
        r.read<int>('id'): r,
    };
    final topTracks = [
      for (final t in tracks.take(top))
        RankedItem(
          key: '${t.id}',
          name: info[t.id]!.read<String>('title'),
          plays: t.n,
          playedMs: t.ms,
          artist: info[t.id]!.read<String?>('artist'),
          coverKey: info[t.id]!.read<String?>('cover_key'),
          available: !info[t.id]!.read<bool>('missing') && !info[t.id]!.read<bool>('ignored'),
        ),
    ];

    // Artists and albums were grouped above, as the library groups them.
    final artistEntries =
        (artistGroups.entries.toList()..sort(
              (a, b) => _byCount(
                a.value.n,
                a.value.ms,
                a.key,
                b.value.n,
                b.value.ms,
                b.key,
              ),
            ))
            .take(top)
            .toList();
    // The artist's cover is the library's: the one most present among the
    // artist's tracks (ties by key).
    final artistCover = <String, ({String cover, int n})>{};
    if (artistEntries.isNotEmpty) {
      for (final r in await _q(
        'SELECT $_artistKeySql AS k, cover_key, SUM(cover_source < 2) AS n FROM tracks '
        'WHERE missing = 0 AND ignored = 0 AND ${libraryRowSql()} AND cover_key IS NOT NULL '
        'AND $_artistKeySql IN (${List.filled(artistEntries.length, '?').join(',')}) '
        'GROUP BY k, cover_key ORDER BY k, n DESC, cover_key',
        [for (final e in artistEntries) Variable.withString(e.key)],
      )) {
        artistCover.putIfAbsent(
          r.read<String>('k'),
          () => (cover: r.read<String>('cover_key'), n: r.read<int>('n')),
        );
      }
    }
    final topArtists = [
      for (final e in artistEntries)
        RankedItem(
          key: e.key,
          name: e.value.name,
          plays: e.value.n,
          playedMs: e.value.ms,
          coverKey: artistCover[e.key]?.cover,
          distinctTracks: e.value.tracks,
        ),
    ];
    final albumEntries =
        (albumGroups.entries.toList()..sort(
              (a, b) => _byCount(
                a.value.n,
                a.value.ms,
                (a.value.name ?? '').toLowerCase(),
                b.value.n,
                b.value.ms,
                (b.value.name ?? '').toLowerCase(),
              ),
            ))
            .take(top)
            .toList();
    final covers = albumEntries.isEmpty
        ? const <String, String?>{}
        : {
            for (final r in await _q(
              'SELECT album_key, $albumCoverSql AS cover FROM tracks WHERE album_key IN '
              '(${List.filled(albumEntries.length, '?').join(',')}) GROUP BY album_key',
              [for (final e in albumEntries) Variable.withString(e.key)],
            ))
              r.read<String>('album_key'): r.read<String?>('cover'),
          };
    final topAlbums = [
      for (final e in albumEntries)
        RankedItem(
          key: e.key,
          name: e.value.name,
          plays: e.value.n,
          playedMs: e.value.ms,
          artist: e.value.artist,
          coverKey: covers[e.key],
          distinctTracks: e.value.tracks,
        ),
    ];

    // The bars: one range sum per day or month, bounded by the local midnights
    // (exact, and the clock changes cannot misplace a listen). Each is an
    // index range, so all together they read the period once.
    final bounds = [
      ...p.bucketStarts.map((d) => d.millisecondsSinceEpoch),
      p.endMs,
    ];
    final sums = [
      for (var i = 0; i + 1 < bounds.length; i++)
        '(SELECT SUM(p.ms_played) FROM plays p JOIN tracks t ON t.id = p.track_id '
            'WHERE p.played_at >= ? AND p.played_at < ? AND ${statsIncludedSql('t')}) AS b$i',
    ];
    final bucketRow = (await _q('SELECT ${sums.join(', ')}', [
      for (var i = 0; i + 1 < bounds.length; i++) ...[
        Variable.withInt(bounds[i]),
        Variable.withInt(bounds[i + 1]),
      ],
    ])).single;
    final perBucket = [
      for (var i = 0; i + 1 < bounds.length; i++)
        bucketRow.read<int?>('b$i') ?? 0,
    ];

    // The hour of the day: listens grouped by quarter hour since the epoch in
    // SQL (every zone offset is a multiple of it), turned into a local hour
    // here, so half-hour zones and clock changes are honoured without a date
    // function per listen.
    final hours = await _q(
      'SELECT p.played_at / 900000 AS q, COUNT(*) AS n FROM plays p '
      'JOIN tracks t ON t.id = p.track_id '
      'WHERE $where AND ${statsIncludedSql('t')} GROUP BY q',
      range,
    );
    final perHour = List.filled(24, 0);
    for (final r in hours) {
      final at = DateTime.fromMillisecondsSinceEpoch(
        r.read<int>('q') * 900000,
      );
      perHour[at.hour] += r.read<int>('n');
    }
    var favouriteHour = 0;
    for (var h = 1; h < 24; h++) {
      if (perHour[h] > perHour[favouriteHour]) favouriteHour = h;
    }

    final first = await _q(
      'SELECT t.id AS id, t.title AS title, t.missing = 0 AND t.ignored = 0 AS here, '
      'p.played_at AS at FROM plays p '
      'JOIN tracks t ON t.id = p.track_id WHERE $where AND ${statsIncludedSql('t')} '
      'ORDER BY p.played_at, p.id LIMIT 1',
      range,
    );

    final against = p.comparisonRange(
      DateTime.fromMillisecondsSinceEpoch(nowMs()),
    );
    // Grouped by track first, as for the rankings: joining every listen of a
    // year costs more than twice as much.
    final before = (await _q(
      'SELECT SUM(a.n) AS n, SUM(a.ms) AS ms '
      'FROM (SELECT p.track_id AS tid, COUNT(*) AS n, SUM(p.ms_played) AS ms '
      'FROM plays p ${p.isYear ? 'INDEXED BY plays_track ' : ''}'
      'WHERE $where GROUP BY p.track_id) a '
      'JOIN tracks t ON t.id = a.tid WHERE ${statsIncludedSql('t')}',
      [
        Variable.withInt(against.start.millisecondsSinceEpoch),
        Variable.withInt(against.end.millisecondsSinceEpoch),
      ],
    )).single;

    return PeriodStats(
      period: p,
      plays: plays,
      playedMs: playedMs,
      distinctTracks: perTrack.length,
      topTracks: topTracks,
      topArtists: topArtists,
      topAlbums: topAlbums,
      msPerBucket: perBucket,
      perHour: perHour,
      comparison: before.read<int?>('n') == null
          ? null
          : (
              start: against.start,
              end: against.end,
              playedMs: before.read<int?>('ms') ?? 0,
            ),
      favouriteHour: favouriteHour,
      firstTitle: first.isEmpty ? null : first.single.read<String>('title'),
      firstId: first.isEmpty || !first.single.read<bool>('here') ? null : first.single.read<int>('id'),
      firstAt: first.isEmpty
          ? null
          : DateTime.fromMillisecondsSinceEpoch(first.single.read<int>('at')),
    );
  }

  /// Listens of library music since [from] as (track id, time), for the
  /// daylist: `plays_at` bounds the read to the period, the join keeps music
  /// that is still there (not missing, not hidden).
  Future<List<({int trackId, DateTime playedAt})>> listensSince(
    DateTime from,
  ) async {
    final rows = await _q(listensSinceSql, [
      Variable.withInt(from.millisecondsSinceEpoch),
    ]);
    return [
      for (final r in rows)
        (
          trackId: r.read<int>('id'),
          playedAt: DateTime.fromMillisecondsSinceEpoch(r.read<int>('at')),
        ),
    ];
  }

  /// The [limit] artists listened to most since [from], by main artist
  /// (`artistKey`, as the library names them). The
  /// measure is the time really played (listens break ties); a history that
  /// has no listens at all falls back to the sum of `play_count`.
  Future<List<ListenedArtist>> topArtistsSince(
    DateTime from, {
    int limit = 15,
  }) async {
    final hasHistory = (await _q(
      'SELECT 1 AS x FROM plays LIMIT 1',
      const [],
    )).isNotEmpty;
    final rows = hasHistory
        ? await _q(
            'SELECT t.artist AS artist, COUNT(*) AS n, SUM(p.ms_played) AS ms '
            'FROM plays p JOIN tracks t ON t.id = p.track_id '
            'WHERE p.played_at >= ? AND t.kind IN ($_listenKinds) AND t.artist IS NOT NULL '
            'AND ${statsIncludedSql('t')} GROUP BY t.artist',
            [Variable.withInt(from.millisecondsSinceEpoch)],
          )
        : await _q(
            'SELECT artist, SUM(play_count) AS n, 0 AS ms FROM tracks '
            'WHERE kind IN ($_listenKinds) AND artist IS NOT NULL AND play_count > 0 '
            'AND ${statsIncludedSql()} GROUP BY artist',
            const [],
          );
    final groups = <String, ({String name, int n, int ms, int best})>{};
    for (final r in rows) {
      final artist = (r.data['artist']! as String).trim();
      final main = extractPrimaryArtist(artist);
      final key = artistKey(artist);
      if (key.isEmpty) continue;
      final n = (r.data['n'] as int?) ?? 0, ms = (r.data['ms'] as int?) ?? 0;
      final cur = groups[key];
      // The spelling shown is the one most listened to.
      final better = cur == null || n > cur.best;
      groups[key] = (
        name: better ? main : cur.name,
        n: (cur?.n ?? 0) + n,
        ms: (cur?.ms ?? 0) + ms,
        best: better ? n : cur.best,
      );
    }
    final out =
        [
          for (final e in groups.entries)
            ListenedArtist(e.key, e.value.name, e.value.n, e.value.ms),
        ]..sort((a, b) {
          final c = b.playedMs.compareTo(a.playedMs);
          if (c != 0) return c;
          final n = b.plays.compareTo(a.plays);
          return n != 0 ? n : a.key.compareTo(b.key);
        });
    return out.take(limit).toList();
  }
}

/// An artist of the «most listened» ranking.
class ListenedArtist {
  const ListenedArtist(this.key, this.name, this.plays, this.playedMs);

  /// `matchKey` of the main artist's name.
  final String key, name;
  final int plays, playedMs;
}

/// The artist key of the library: lower-cased (ASCII only, as SQLite's
/// `lower()`) and trimmed; empty for no artist.
String _artistKey(String? artist) {
  final t = (artist ?? '').trim();
  final b = StringBuffer();
  for (final c in t.codeUnits) {
    b.writeCharCode(c >= 65 && c <= 90 ? c + 32 : c);
  }
  return b.toString();
}

/// The smaller of two texts (SQLite's `MIN()`, which the old query used), null
/// ignored.
String? _minText(String? a, String? b) {
  if (a == null) return b;
  if (b == null) return a;
  return a.compareTo(b) <= 0 ? a : b;
}

/// Most listens first, then most time, then by name.
int _byCount(int an, int ams, String asort, int bn, int bms, String bsort) {
  final c = bn.compareTo(an);
  if (c != 0) return c;
  final m = bms.compareTo(ams);
  return m != 0 ? m : asort.compareTo(bsort);
}
