import 'dart:io';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';

void main() {
  test('a thumbnail never overwrites a row of the same album that already has a real cover', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = StreamRowRepository(db)..coverFetch = (url, albumNow) async => (key: 'thumb', real: false);
    const first = YtResult(id: 'aaaaaaaaaaa', title: 'One', channel: 'Art', artists: ['Art'], album: 'Alb', duration: null);
    await repo.saveStream(first);
    await repo.coverDownloadsDone;
    await (db.update(db.tracks)).write(const TracksCompanion(hasCover: Value(true), coverKey: Value('real')));
    await repo.saveStream(const YtResult(
        id: 'bbbbbbbbbbb', title: 'Two', channel: 'Art', artists: ['Art'], album: 'Alb', duration: null, thumbnailUrl: 'https://i.ytimg.com/vi/b/hq.jpg'));
    await repo.coverDownloadsDone;
    final one = await (db.select(db.tracks)..where((t) => t.path.equals('stream:youtube:aaaaaaaaaaa'))).getSingle();
    expect((one.coverKey, one.hasCover), ('real', true));
  });

  test('saveStream then reopen the DB offline: columns and the thumbnail are there', () async {
    final file = File(p.join(tempDir().path, 'codecore.sqlite'));
    var db = AppDatabase(NativeDatabase(file));
    final repo = StreamRowRepository(db)..coverFetch = (url, albumNow) async => (key: 'thumb-of-${await albumNow()}', real: false);
    final id = await repo.saveStream(const YtResult(
      id: 'dQw4w9WgXcQ', title: 'Time', channel: 'Pink Floyd', artists: ['Pink Floyd'], album: 'Dark Side',
      duration: Duration(seconds: 413), thumbnailUrl: 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hq.jpg',
    ));
    await repo.coverDownloadsDone;
    await db.close();

    db = AppDatabase(NativeDatabase(file)); // no fetcher: the second start is offline
    addTearDown(db.close);
    final t = (await db.select(db.tracks).get()).single;
    expect(t.id, id);
    expect((t.path, t.kind, t.saved, t.title, t.artist, t.album, t.durationMs), ('stream:youtube:dQw4w9WgXcQ', 2, true, 'Time', 'Pink Floyd', 'Dark Side', 413000));
    expect(t.albumKey, 'stream|pink floyd|dark side');
    expect((t.coverKey, t.hasCover, t.coverSource), ('thumb-of-stream|pink floyd|dark side', false, 0)); // something to show, no real cover yet
  });
}
