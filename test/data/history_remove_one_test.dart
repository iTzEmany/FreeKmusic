// F-1687, F-1767: removing one listen or all of them, on this device only, and staying removed through the sync.
import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/clock.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/db/tables.dart';
import 'package:codecore/data/repositories/history_queries.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/stats_queries.dart';
import 'package:codecore/data/sync/collection_sync.dart';
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/data/sync/tables_sync.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

int _ms(DateTime d) => d.millisecondsSinceEpoch;
final _now = DateTime(2026, 6, 15, 12);
DateTime _june(int day) => DateTime(2026, 6, day, 9);

/// A device with one track, the same one on both under another root.
class _Dev {
  _Dev(this.root) : db = track(AppDatabase(NativeDatabase.memory()));

  final String root;
  final AppDatabase db;
  late int trackId;
  late final sync = PlaylistSyncRepository(db);
  late final history = PlayHistoryRepository(db);

  Future<void> seed() async {
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: root, addedAt: 1));
    trackId = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '$root/a.mp3', title: 'a', artist: const Value('Art'), albumKey: 'k', format: 'mp3', sizeBytes: 1,
        mtimeMs: 1, addedAt: 1, durationMs: const Value(180000), folderId: Value(folder)));
  }

  Future<int> listen(DateTime at) => history.start(trackId, _ms(at), msPlayed: 1000);

  Future<List<int>> listens() async => [for (final p in await db.select(db.plays).get()) p.playedAt]..sort();

  Future<SyncPlan> planFrom(_Dev other) async {
    final sent = [
      for (final x in await other.sync.plays()) ?PlayEntry.tryParse(jsonDecode(jsonEncode(x.toJson()))),
    ];
    return sync.plan(await sync.export(), SyncSide(tables: TablesBundle(plays: sent), tombstones: await other.sync.tombstones()),
        resolver: await sync.resolver(), settings: const {}, mine: true, history: true);
  }

  Future<void> pull(_Dev other) async =>
      sync.apply(await planFrom(other), applyCollections: true, resolver: await sync.resolver());
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late _Dev a, b;

  setUp(() async {
    nowMsOverride = () => _ms(_now);
    addTearDown(() => nowMsOverride = null);
    a = _Dev('/a');
    b = _Dev('/b');
    await a.seed();
    await b.seed();
  });

  Future<(int, int)> monthFigures() async => (
        (await HistoryQueries(a.db).bucketsOf(DateTime(2026, 6))).values.fold(0, (n, d) => n + d.plays),
        (await StatsQueries(a.db).period(StatsPeriod.month(2026, 6))).plays,
      );

  test('a removed listen leaves the day and the statistics; «Annulla» puts it back as it was', () async {
    await a.listen(_june(1));
    final id = await a.listen(_june(2));
    final rows = await a.db.select(a.db.plays).get();
    final removed = await a.history.remove([id]);
    expect(removed.single.id, id);
    expect(await monthFigures(), (1, 1));

    await a.history.restore(removed);
    expect(await a.db.select(a.db.plays).get(), rows);
    expect(await monthFigures(), (2, 2));
    expect(await a.db.select(a.db.syncTombstones).get(), isEmpty);
  });

  test('play counts and last play stay, removed or cleared', () async {
    final id = await a.listen(_june(1));
    await a.db.customUpdate('UPDATE tracks SET play_count = 3, last_played_at = 7');
    await a.history.remove([id]);
    await a.history.clear();
    final t = await a.db.select(a.db.tracks).getSingle();
    expect((t.playCount, t.lastPlayedAt), (3, 7));
  });

  test('removed on A: two syncs both ways, it stays away from A and stays on B', () async {
    await a.listen(_june(1));
    final id = await a.listen(_june(2));
    await b.pull(a);
    await a.history.remove([id]);
    expect((await a.planFrom(b)).collections.tables.plays, isEmpty, reason: 'the preview does not count it');
    for (var round = 0; round < 2; round++) {
      await a.pull(b);
      await b.pull(a);
    }
    expect(await a.listens(), [_ms(_june(1))]);
    expect(await b.listens(), [_ms(_june(1)), _ms(_june(2))]);
  });

  test('cleared on A: it stays empty, B keeps its own, and a later listen of B arrives', () async {
    await a.listen(_june(1));
    await b.pull(a);
    await a.history.clear();
    for (var round = 0; round < 2; round++) {
      await a.pull(b);
      await b.pull(a);
    }
    expect(await a.listens(), isEmpty);
    expect(await b.listens(), [_ms(_june(1))]);
    await b.listen(_june(16));
    nowMsOverride = () => _ms(_june(18)); // the day after: a listen ahead of the clock is not accepted
    await a.pull(b);
    expect(await a.listens(), [_ms(_june(16))]);
  });

  test('nothing of the marks is sent', () async {
    await a.history.remove([await a.listen(_june(1))]);
    await a.history.clear();
    expect(await a.db.select(a.db.syncTombstones).get(), hasLength(1), reason: 'the clear covers the removal');
    await a.history.remove([await a.listen(_june(20))]);
    expect(await a.db.select(a.db.syncTombstones).get(), hasLength(2));
    expect(await a.sync.tombstones(), isEmpty);
  });

  test('a listen dated tomorrow does not come back, and a real one of the day after enters', () async {
    await a.listen(_june(16));
    await b.pull(a);
    await a.history.clear();
    final marks = await a.db.select(a.db.syncTombstones).get();
    expect({for (final m in marks) (m.kind, m.key, m.deletedAt)}, {
      (TombstoneKind.playsCleared, kPlaysClearedKey, _ms(_now)),
      (TombstoneKind.play, '${_ms(_june(16))}', _ms(_now)),
    });
    await b.listen(_june(17));
    nowMsOverride = () => _ms(_june(18));
    await a.pull(b);
    expect(await a.listens(), [_ms(_june(17))]);
  });

  test('«Annulla» after «Svuota» brings nothing back', () async {
    final removed = await a.history.remove([await a.listen(_june(1))]);
    await a.history.clear();
    await a.history.restore(removed);
    expect(await a.listens(), isEmpty);
  });

  test('a 1.9.0 device sends its listens: the removed one is left out, no error', () async {
    final id = await a.listen(_june(1));
    await a.history.remove([id]);
    final raw = jsonDecode(File('test/fixtures/wire/1.9.0/sync/collections.json').readAsStringSync()) as Map<String, dynamic>;
    final old = [for (final p in raw['plays'] as List) ?PlayEntry.tryParse(p)];
    final plan = await a.sync.plan(await a.sync.export(), SyncSide(tables: TablesBundle(plays: old)),
        resolver: await a.sync.resolver(), settings: const {}, mine: true, history: true);
    await a.sync.apply(plan, applyCollections: true, resolver: await a.sync.resolver());
    expect(await a.listens(), isEmpty);
  });

  test('cleared with the clock ahead: once it is right, a sync lets the later listens in and the old ones stay out',
      () async {
    await b.listen(_june(1));
    nowMsOverride = () => _ms(DateTime(2030));
    await a.history.clear();
    nowMsOverride = () => _ms(_now);
    await a.pull(b);
    expect(await a.listens(), isEmpty);
    await b.listen(_june(16));
    nowMsOverride = () => _ms(_june(18));
    await a.pull(b);
    expect(await a.listens(), [_ms(_june(16))]);
  });

  test('cleared while the preview is open: its listens do not come in', () async {
    await b.listen(_june(1));
    final plan = await a.planFrom(b);
    expect(plan.collections.tables.plays, hasLength(1));
    await a.history.clear();
    await a.sync.apply(plan, applyCollections: true, resolver: await a.sync.resolver());
    expect(await a.listens(), isEmpty);
  });

  test('«Annulla» after a sync puts the listen back once', () async {
    final id = await a.listen(_june(1));
    await b.pull(a);
    final removed = await a.history.remove([id]);
    await a.pull(b);
    expect(await a.history.restore(removed), 1);
    await a.pull(b);
    expect(await a.listens(), [_ms(_june(1))]);
  });

  test('two listens at the same instant, removed together, both come back', () async {
    final removed = await a.history.remove([await a.listen(_june(1)), await a.listen(_june(1))]);
    expect(await a.history.restore(removed), 2);
    expect(await a.listens(), hasLength(2));
    expect(await a.db.select(a.db.syncTombstones).get(), isEmpty);
  });

  test('«Annulla» when the track is gone says so, and leaves no mark that would keep the listen out', () async {
    final removed = await a.history.remove([await a.listen(_june(1))]);
    await a.db.delete(a.db.tracks).go();
    expect(await a.history.restore(removed), 0);
    expect(await a.db.select(a.db.syncTombstones).get(), isEmpty);
  });
}
