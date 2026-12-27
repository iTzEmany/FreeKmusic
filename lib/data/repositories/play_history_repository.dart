import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../db/app_database.dart';
import '../db/chunked.dart';
import '../db/tables.dart' show TombstoneKind, kPlaysClearedKey;
import 'sync_tombstone_repository.dart';
import 'track_kinds.dart';

/// The listening history (`plays`): one row per listen that counted as played.
/// The Jam, on its own backend, writes its listens through `JamListenRecorder`.
class PlayHistoryRepository {
  PlayHistoryRepository(this._db);

  final AppDatabase _db;

  /// Opens a row for a listen that has just counted as played.
  Future<int> start(
    int trackId,
    int playedAt, {
    int? context,
    String? contextName,
    String? contextUuid,
    int msPlayed = 0,
  }) => _db.into(_db.plays).insert(
        PlaysCompanion.insert(
          trackId: trackId,
          playedAt: playedAt,
          msPlayed: Value(msPlayed),
          context: Value(context),
          contextName: Value(contextName),
          contextUuid: Value(contextUuid),
        ),
      );

  /// Sets the time really spent playing (it only ever grows while the track
  /// is on, so the last call wins).
  Future<void> finish(int playId, int msPlayed) => (_db.update(_db.plays)
        ..where((p) => p.id.equals(playId)))
      .write(PlaysCompanion(msPlayed: Value(msPlayed)));

  Future<int> count() async {
    final c = _db.plays.id.count();
    final row = await (_db.selectOnly(_db.plays)..addColumns([c])).getSingle();
    return row.read(c) ?? 0;
  }

  /// «Un anno fa oggi» (R-363): for each past year since the first listen, the
  /// local window [day - 3, day + 4) around [now]'s day and month; the tracks
  /// (files only, D-83) most played in it first. Groups under [kYearAgoMin]
  /// tracks are left out. Newest year first.
  Future<List<YearAgoGroup>> yearAgo(DateTime now) async {
    final minAt = _db.plays.playedAt.min();
    final first = await (_db.selectOnly(
      _db.plays,
    )..addColumns([minAt])).map((r) => r.read(minAt)).getSingle();
    if (first == null) return const [];
    final firstYear = DateTime.fromMillisecondsSinceEpoch(first).year;
    // DateTime normalises month ends, year ends and 29 February; firstYear - 1 because its window can spill into January.
    final windows = <int, (int, int)>{
      for (var y = now.year - 1; y >= firstYear - 1; y--)
        now.year - y: (
          DateTime(y, now.month, now.day - 3).millisecondsSinceEpoch,
          DateTime(y, now.month, now.day + 4).millisecondsSinceEpoch,
        ),
    };
    if (windows.isEmpty) return const [];
    final inAny = windows.values
        .map((w) => _db.plays.playedAt.isBetweenValues(w.$1, w.$2 - 1))
        .reduce((a, b) => a | b);
    final rows =
        await (_db.select(_db.plays).join([
              innerJoin(_db.tracks, _db.tracks.id.equalsExp(_db.plays.trackId)),
            ])..where(
              inAny &
                  _db.tracks.kind.equals(kMusicKind) &
                  _db.tracks.missing.equals(false) &
                  _db.tracks.ignored.equals(false) &
                  _db.tracks.excludeFromStats.equals(false),
            ))
            .get();
    final byYear = <int, Map<int, (Track, int)>>{};
    for (final r in rows) {
      final at = r.readTable(_db.plays).playedAt;
      final t = r.readTable(_db.tracks);
      final ago = windows.entries
          .firstWhere((e) => at >= e.value.$1 && at < e.value.$2)
          .key;
      final m = byYear.putIfAbsent(ago, () => {});
      m[t.id] = (t, (m[t.id]?.$2 ?? 0) + 1);
    }
    return [
      for (final ago in byYear.keys.toList()..sort())
        if (byYear[ago]!.length >= kYearAgoMin)
          YearAgoGroup(ago, [
            for (final e
                in byYear[ago]!.values.toList()..sort((a, b) {
                  final c = b.$2.compareTo(a.$2);
                  return c != 0 ? c : a.$1.id.compareTo(b.$1.id);
                }))
              e.$1,
          ]),
    ];
  }

  /// «Togli»: deletes the listens and marks their instants in one transaction, so a sync does not bring them back
  /// here (the mark never leaves the device). Play counts stay. Returns the removed rows, for [restore].
  Future<List<Play>> remove(List<int> playIds) => _db.transaction(() async {
        final rows = await inChunks(playIds, (c) => (_db.select(_db.plays)..where((p) => p.id.isIn(c))).get());
        final marks = SyncTombstoneRepository(_db);
        for (final r in rows) {
          await marks.record(TombstoneKind.play, '${r.playedAt}');
        }
        for (final chunk in chunked(playIds)) {
          await (_db.delete(_db.plays)..where((p) => p.id.isIn(chunk))).go();
        }
        return rows;
      });

  /// «Annulla»: puts [rows] back with their ids and drops their marks. A row whose mark is gone (cleared since, or
  /// already brought back by a backup) or whose track is gone is left out; in the second case the mark goes too, so a
  /// sync can still bring the listen. Returns how many came back.
  Future<int> restore(List<Play> rows) => _db.transaction(() async {
        final marks = SyncTombstoneRepository(_db);
        final marked = [
          for (final r in rows)
            if (await marks.deletedAt(TombstoneKind.play, '${r.playedAt}') != null) r,
        ];
        var back = 0;
        for (final r in marked) {
          await marks.clear(TombstoneKind.play, '${r.playedAt}');
          if (await (_db.select(_db.tracks)..where((t) => t.id.equals(r.trackId))).getSingleOrNull() == null) continue;
          await _db.into(_db.plays).insert(r, mode: InsertMode.insertOrIgnore);
          back++;
        }
        return back;
      });

  /// «Svuota»: forgets every listen here and marks the moment, so a sync brings none of them back. Play counts,
  /// favourites and playlists are not touched. Returns how many listens went.
  Future<int> clear() => _db.transaction(() async {
        final now = nowMs();
        // Dated ahead of now (a wrong clock): the date of the clear does not cover them, a mark each does.
        await _db.customInsert(
          'INSERT OR REPLACE INTO sync_tombstones (kind, key, deleted_at) '
          'SELECT DISTINCT ?, CAST(played_at AS TEXT), ? FROM plays WHERE played_at > ?',
          variables: [Variable.withString(TombstoneKind.play), Variable.withInt(now), Variable.withInt(now)],
          updates: {_db.syncTombstones},
        );
        final gone = await _db.delete(_db.plays).go();
        await _db.customUpdate(
          'DELETE FROM sync_tombstones WHERE kind = ? AND CAST(key AS INTEGER) <= ?',
          variables: [Variable.withString(TombstoneKind.play), Variable.withInt(now)],
          updates: {_db.syncTombstones},
        );
        await SyncTombstoneRepository(_db).record(TombstoneKind.playsCleared, kPlaysClearedKey, at: now);
        return gone;
      });
}

/// Fewest tracks a «Un anno fa oggi» group needs.
const kYearAgoMin = 5;

/// The tracks listened to [yearsAgo] years ago around today, most played first.
class YearAgoGroup {
  const YearAgoGroup(this.yearsAgo, this.tracks);

  final int yearsAgo;
  final List<Track> tracks;
}

/// One listen with the track it was of.
class HistoryEntry {
  const HistoryEntry(this.play, this.track);

  final Play play;
  final Track track;

  DateTime get at => DateTime.fromMillisecondsSinceEpoch(play.playedAt);
}

/// Day headers (as the date at local midnight) and entries, in the order
/// given (most recent first): the list the history screen shows.
List<Object> groupHistoryByDay(List<HistoryEntry> entries) {
  final out = <Object>[];
  DateTime? day;
  for (final e in entries) {
    final d = DateTime(e.at.year, e.at.month, e.at.day);
    if (d != day) {
      out.add(d);
      day = d;
    }
    out.add(e);
  }
  return out;
}
