import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/cover_rows_repository.dart';
import 'package:codecore/data/repositories/duplicate_repository.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// A saved stream shows a thumbnail (coverKey set, hasCover false): readers must not take it for a real cover.
void main() {
  late AppDatabase db;
  late CoverRowsRepository covers;
  var n = 0;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    covers = CoverRowsRepository(db);
    addTearDown(db.close);
  });

  Future<Track> add({
    String album = 'stream|a',
    int kind = 2,
    String? key,
    bool has = false,
    int source = 0,
    String? path,
  }) async {
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: path ?? 'stream:youtube:${n++}', title: 't', albumKey: album, format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 0,
          kind: Value(kind), coverKey: Value(key), hasCover: Value(has), coverSource: Value(source)));
    return (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();
  }

  Future<Track> get(int id) => (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();

  test('setCoverForAlbum overwrites the thumbnail of every automatic row of the album, never a hand-picked cover', () async {
    final a = await add(key: 'thumb');
    final b = await add(key: 'thumb');
    final mine = await add(key: 'mine', has: true, source: 2);
    final other = await add(album: 'stream|b', key: 'thumb-b');
    await covers.setCoverForAlbum('stream|a', true, 'real');
    expect([(await get(a.id)).coverKey, (await get(b.id)).coverKey, (await get(mine.id)).coverKey, (await get(other.id)).coverKey],
        ['real', 'real', 'mine', 'thumb-b']);
    expect((await get(a.id)).hasCover, isTrue);
  });

  test('a row with a hand-picked album cover that moves to an album holding only a thumbnail takes it as «not a cover»', () async {
    await add(album: 'stream|b', key: 'thumb-b');
    final mover = await add(key: 'pick', has: true, source: 1);
    await covers.settleMovedCover(mover, 'stream|b');
    expect(((await get(mover.id)).coverKey, (await get(mover.id)).hasCover, (await get(mover.id)).coverSource), ('thumb-b', false, 0));
  });

  test('the same move prefers a real cover of the new album over a thumbnail', () async {
    await add(album: 'stream|b', key: 'thumb-b');
    await add(album: 'stream|b', key: 'real-b', has: true);
    final mover = await add(key: 'pick', has: true, source: 1);
    await covers.settleMovedCover(mover, 'stream|b');
    expect(((await get(mover.id)).coverKey, (await get(mover.id)).hasCover), ('real-b', true));
  });

  test('a new row of an album with only a thumbnail (freshAlbumCover) gets it with hasCover false', () async {
    await add(album: 'stream|b', key: 'thumb-b');
    final fresh = await covers.freshAlbumCover(TracksCompanion.insert(
        path: 'p', title: 't', albumKey: 'stream|b', format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 0));
    expect((fresh.coverKey.value, fresh.hasCover.value), ('thumb-b', false));
  });

  test('promoting a saved stream: its thumbnail is not the cover of the file; a real or hand-picked cover stays', () async {
    final repo = StreamRowRepository(db);
    final file = File('${Directory.systemTemp.path}/no-such-file.m4a'); // stat of a missing file is fine
    final thumb = await add(path: 'stream:youtube:t1', key: 'thumb');
    final real = await add(path: 'stream:youtube:r1', key: 'real', has: true);
    final mine = await add(path: 'stream:youtube:m1', key: 'mine', has: true, source: 2);
    for (final (r, key) in [(thumb, 'youtube:t1'), (real, 'youtube:r1'), (mine, 'youtube:m1')]) {
      await repo.promoteStreamRow(key, '/m/${r.id}.m4a', 1, file);
    }
    expect([(await get(thumb.id)).coverKey, (await get(real.id)).coverKey, (await get(mine.id)).coverKey], [null, 'real', 'mine']);
    expect((await get(thumb.id)).kind, 0);
  });

  test('a downloaded file that already owns the path does not inherit the thumbnail of the shadow row', () async {
    final file = await add(kind: 0, path: '/m/a.m4a', album: 'artist|album');
    final shadow = await add(key: 'thumb');
    await DuplicateRepository(db).merge(file.id, [shadow.id]);
    expect(((await get(file.id)).coverKey, (await get(file.id)).hasCover), (null, false));
  });

  test('a real cover on the shadow row does go to the file without one', () async {
    final file = await add(kind: 0, path: '/m/a.m4a', album: 'artist|album');
    final shadow = await add(key: 'real', has: true);
    await DuplicateRepository(db).merge(file.id, [shadow.id]);
    expect(((await get(file.id)).coverKey, (await get(file.id)).hasCover), ('real', true));
  });
}
