import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/device_inventory_repository.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/core/import_row.dart' show LibraryEntryLite;
import 'package:codecore/data/backup/track_resolver.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/data/sync/collection_sync.dart' show kMaxSyncItems;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

TracksCompanion _t(String title, {String? dir, int? folder, bool missing = false, bool ignored = false}) =>
    TracksCompanion.insert(
      path: '/m/${dir ?? ''}$title.mp3',
      title: title,
      albumKey: 'k',
      format: 'mp3',
      sizeBytes: 1,
      mtimeMs: 1,
      addedAt: 1,
      artist: Value('Art $title'),
      durationMs: const Value(180000),
      folderId: Value(folder),
      missing: Value(missing),
      ignored: Value(ignored),
    );

void main() {
  late AppDatabase db;
  late DeviceInventoryRepository repo;
  late PlaylistSyncRepository sync;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DeviceInventoryRepository(db);
    sync = PlaylistSyncRepository(db);
  });
  tearDown(() => db.close());

  Future<Set<int>> rows(String device) async =>
      {for (final r in await (db.select(db.deviceTracks)..where((t) => t.deviceId.equals(device))).get()) r.trackId};

  test('replace keeps only the refs that resolve, stores name and total, and rewrites the old rows', () async {
    await TrackWriteRepository(db).upsertBatch([_t('a'), _t('b'), _t('c')]);
    final ids = {for (final t in await db.select(db.tracks).get()) t.title: t.id};
    TrackRef ref(String n) => TrackRef(title: n, artist: 'Art $n', durationMs: 180000);

    final n = await repo.replace('d1', 'Phone', [ref('a'), ref('b'), ref('zzz')], await sync.resolver());
    expect(n, 2);
    expect(await rows('d1'), {ids['a'], ids['b']});
    var d = (await repo.watchDevices().first).single;
    expect((d.deviceId, d.name, d.total), ('d1', 'Phone', 3), reason: 'total counts what the device holds');

    await repo.replace('d1', 'Phone 2', [ref('c')], await sync.resolver());
    expect(await rows('d1'), {ids['c']}, reason: 'the old rows are replaced, not added to');
    d = (await repo.watchDevices().first).single;
    expect((d.name, d.total), ('Phone 2', 1));
  });

  test('a tie resolves to none; devices do not mix; remove forgets one device only', () async {
    await TrackWriteRepository(db).upsertBatch([_t('a'), _t('a', dir: 'copy/')]);
    final r = await sync.resolver();
    await repo.replace('d1', 'One', [const TrackRef(title: 'a', artist: 'Art a', durationMs: 180000)], r);
    expect(await rows('d1'), isEmpty, reason: 'two equal candidates: none, never a wrong match');
    await repo.replace('d2', 'Two', [const TrackRef(title: 'a', artist: 'Art a', durationMs: 180000, relPath: 'a.mp3')], r);
    await repo.replace('d3', 'Three', [], r);
    await repo.remove('d3');
    expect([for (final d in await repo.watchDevices().first) d.deviceId], ['d1', 'd2']);
    await repo.remove('d2');
    expect(await rows('d2'), isEmpty);
    expect((await repo.watchDevices().first).single.deviceId, 'd1');
  });

  test('deleting a track removes its device_tracks rows (cascade)', () async {
    await TrackWriteRepository(db).upsertBatch([_t('a'), _t('b')]);
    final r = await sync.resolver();
    await repo.replace('d1', 'One', [
      const TrackRef(title: 'a', artist: 'Art a', durationMs: 180000),
      const TrackRef(title: 'b', artist: 'Art b', durationMs: 180000),
    ], r);
    final a = (await db.select(db.tracks).get()).firstWhere((t) => t.title == 'a');
    await (db.delete(db.tracks)..where((t) => t.id.equals(a.id))).go();
    expect(await rows('d1'), hasLength(1));
  });

  test('inventory(): music present and not hidden only, as portable refs', () async {
    await TrackWriteRepository(db).upsertBatch([
      _t('ok'),
      _t('gone', missing: true),
      _t('hid', ignored: true),
    ]);
    expect([for (final r in await sync.inventory()) r.title], ['ok']);
  });

  test('remove deletes the device_tracks rows too; updatedAt is set; total counts distinct refs', () async {
    await TrackWriteRepository(db).upsertBatch([_t('a')]);
    const a = TrackRef(title: 'a', artist: 'Art a', durationMs: 180000);
    await repo.replace('d1', 'One', [a, a, const TrackRef(title: 'zzz')], await sync.resolver());
    final d = (await repo.watchDevices().first).single;
    expect(d.total, 2, reason: 'a duplicate ref is one');
    expect(d.updatedAt, greaterThan(0));
    expect(await rows('d1'), hasLength(1));
    await repo.remove('d1');
    expect(await db.select(db.deviceTracks).get(), isEmpty);
    expect(await db.select(db.deviceInventories).get(), isEmpty);
  });

  test('a failing replace changes nothing (one transaction)', () async {
    await TrackWriteRepository(db).upsertBatch([_t('a')]);
    await repo.replace('d1', 'One', [const TrackRef(title: 'a', artist: 'Art a', durationMs: 180000)], await sync.resolver());
    final stale = TrackResolver(
      [const LibraryEntryLite(id: 9999, title: 'ghost', artist: null, durationMs: 1)],
      const {},
    );
    await expectLater(repo.replace('d1', 'Renamed', [const TrackRef(title: 'ghost')], stale), throwsA(anything));
    expect((await repo.watchDevices().first).single.name, 'One');
    expect(await rows('d1'), hasLength(1));
  });

  test('inventory(): streams and episodes are left out', () async {
    await TrackWriteRepository(db).upsertBatch([_t('ok')]);
    for (final k in [1, 2]) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
            path: 'k$k', title: 'k$k', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, kind: Value(k)));
    }
    expect([for (final r in await sync.inventory()) r.title], ['ok']);
  });

  test('inventory() sends at most kMaxSyncItems refs', () async {
    await db.batch((b) => b.insertAll(db.tracks, [
          for (var i = 0; i <= kMaxSyncItems; i++)
            TracksCompanion.insert(path: '/m/$i.mp3', title: 't$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1),
        ]));
    expect(await sync.inventory(), hasLength(kMaxSyncItems));
  });

  test('20000 refs against a 20000-track library resolve and are saved in under 5 s (R126)', () async {
    await TrackWriteRepository(db).upsertBatch([for (var i = 0; i < 20000; i++) _t('song $i')]);
    final refs = [
      for (var i = 0; i < 20000; i++) TrackRef(title: 'song $i', artist: 'Art song $i', durationMs: 180000),
    ];
    final sw = Stopwatch()..start();
    final n = await repo.replace('big', 'Big', refs, await sync.resolver());
    sw.stop();
    expect(n, 20000);
    expect(sw.elapsed, lessThan(const Duration(seconds: 5)), reason: 'took ${sw.elapsed}');
  });
}
