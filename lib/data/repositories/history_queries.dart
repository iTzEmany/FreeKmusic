import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../db/chunked.dart';
import 'play_history_repository.dart';
import 'track_kinds.dart';

/// Listens of one block of the History screen.
const kHistoryBlock = 200;

/// A position in the history, newest first: the listens «before» it are older (same instant: smaller id).
typedef HistoryCursor = ({int playedAt, int id});

/// The cursor that starts a list at the listens before [until] (a day or month end).
HistoryCursor historyCursorBefore(DateTime until) => (playedAt: until.millisecondsSinceEpoch, id: 0);

HistoryCursor historyCursorOf(HistoryEntry e) => (playedAt: e.play.playedAt, id: e.play.id);

/// How many listens and how long, of what the History lists.
typedef DayTotal = ({int plays, int ms});

/// What the History lists: nothing missing or hidden, music and streams.
final _visible = 't.missing = 0 AND t.ignored = 0 AND t.kind IN (${listenKinds.join(',')})';

/// `CROSS JOIN` fixes the order: `plays` first through `plays_at`, so a block neither sorts nor reads the rest.
final _from = 'FROM plays p CROSS JOIN tracks t ON t.id = p.track_id WHERE $_visible';

/// The SQL of a block ([HistoryQueries.page]) and, narrowed, of the other list reads; public for the test of its
/// query plan. [before] and [from] each take a `(played_at, id)` pair of variables, in this order.
String historyPageSql({bool before = false, bool from = false, List<int>? trackIds, List<int>? playIds, String? columns}) =>
    'SELECT ${columns ?? 'p.id AS p_id, p.track_id AS p_track, p.played_at AS p_at, p.ms_played AS p_ms, '
        'p.context AS p_context, p.context_name AS p_name, p.context_uuid AS p_uuid, t.*'} $_from'
    '${before ? ' AND (p.played_at, p.id) < (?, ?)' : ''}'
    '${from ? ' AND (p.played_at, p.id) >= (?, ?)' : ''}'
    // Ids are ints, so inlined (no variable cap); the `+` keeps the `plays_at` order.
    '${trackIds == null ? '' : ' AND +p.track_id IN (${trackIds.join(',')})'}'
    '${playIds == null ? '' : ' AND p.id IN (${playIds.join(',')})'}'
    ' ORDER BY p.played_at DESC, p.id DESC';

/// Reads of the History screen, by block and by period. Periods are local calendar days: never `/ 86400000`.
class HistoryQueries {
  HistoryQueries(this._db);

  final AppDatabase _db;

  Future<List<QueryRow>> _q(String sql, [List<int> vars = const []]) => _db
      .customSelect(sql, variables: [for (final v in vars) Variable.withInt(v)], readsFrom: {_db.plays, _db.tracks})
      .get();

  HistoryEntry _entry(QueryRow r) => HistoryEntry(
        Play(
          id: r.read<int>('p_id'),
          trackId: r.read<int>('p_track'),
          playedAt: r.read<int>('p_at'),
          msPlayed: r.read<int>('p_ms'),
          context: r.readNullable<int>('p_context'),
          contextName: r.readNullable<String>('p_name'),
          contextUuid: r.readNullable<String>('p_uuid'),
        ),
        _db.tracks.map(r.data),
      );

  /// The next [limit] listens before [before] (from the newest when null), of [trackIds] only when given.
  Future<List<HistoryEntry>> page({HistoryCursor? before, List<int>? trackIds, int limit = kHistoryBlock}) async => [
        for (final r in await _q(
          '${historyPageSql(before: before != null, trackIds: trackIds)} LIMIT $limit',
          [if (before != null) ...[before.playedAt, before.id]],
        ))
          _entry(r),
      ];

  /// The listens from [from] (included) to [to] (excluded), newest first, as id -> track id; null = no bound.
  Future<Map<int, int>> ids({HistoryCursor? from, HistoryCursor? to, List<int>? trackIds}) async => {
        for (final r in await _q(
          historyPageSql(before: to != null, from: from != null, trackIds: trackIds, columns: 'p.id AS p_id, p.track_id AS p_track'),
          [
            if (to != null) ...[to.playedAt, to.id],
            if (from != null) ...[from.playedAt, from.id],
          ],
        ))
          r.read<int>('p_id'): r.read<int>('p_track'),
      };

  /// The listens [playIds] with their tracks, in no given order.
  Future<List<HistoryEntry>> byIds(List<int> playIds) => inChunks(
        playIds,
        (c) async => [for (final r in await _q(historyPageSql(playIds: c))) _entry(r)],
      );

  /// The listened tracks, with only the fields a search looks at filled in: `(id, title, artist, album)`.
  Future<List<ListenedTrack>> listenedTracks() async => [
        for (final r in await _q(
          'SELECT t.id AS id, t.title AS title, t.artist AS artist, t.album AS album FROM tracks t '
          'WHERE $_visible AND EXISTS (SELECT 1 FROM plays p WHERE p.track_id = t.id)',
        ))
          (
            id: r.read<int>('id'),
            title: r.read<String>('title'),
            artist: r.readNullable<String>('artist'),
            album: r.readNullable<String>('album'),
          ),
      ];

  Future<List<QueryRow>> _between(DateTime start, DateTime end) => _q(
        'SELECT p.played_at AS at, p.ms_played AS ms $_from AND p.played_at >= ? AND p.played_at < ?',
        [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      );

  /// The totals of each day of [month] that has listens, keyed by its local midnight.
  Future<Map<DateTime, DayTotal>> bucketsOf(DateTime month) async {
    final out = <DateTime, DayTotal>{};
    for (final r in await _between(DateTime(month.year, month.month), DateTime(month.year, month.month + 1))) {
      final at = DateTime.fromMillisecondsSinceEpoch(r.read<int>('at'));
      final day = DateTime(at.year, at.month, at.day), t = out[day] ?? (plays: 0, ms: 0);
      out[day] = (plays: t.plays + 1, ms: t.ms + r.read<int>('ms'));
    }
    return out;
  }

  /// The listens of each of the 12 months of [year] (index 0 = January).
  Future<List<int>> monthsOf(int year) async {
    final out = List.filled(12, 0);
    for (final r in await _between(DateTime(year), DateTime(year + 1))) {
      out[DateTime.fromMillisecondsSinceEpoch(r.read<int>('at')).month - 1]++;
    }
    return out;
  }

  /// The oldest listed listen (the calendar stops at its month); null when there is none.
  Future<DateTime?> first() async {
    final r = await _q('SELECT p.played_at AS at $_from ORDER BY p.played_at LIMIT 1');
    return r.isEmpty ? null : DateTime.fromMillisecondsSinceEpoch(r.single.read<int>('at'));
  }
}

typedef ListenedTrack = ({int id, String title, String? artist, String? album});
