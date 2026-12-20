// Flipped by F-1538 (fase 246)
import 'dart:io';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';

void main() {
  test('saveStream then reopen the DB: columns are there, coverKey stays empty without enrichment', () async {
    final file = File(p.join(tempDir().path, 'codecore.sqlite'));
    var db = AppDatabase(NativeDatabase(file));
    final id = await StreamRowRepository(db).saveStream(const YtResult(
      id: 'dQw4w9WgXcQ', title: 'Time', channel: 'Pink Floyd', artists: ['Pink Floyd'], album: 'Dark Side',
      duration: Duration(seconds: 413), thumbnailUrl: 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hq.jpg',
    ));
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final t = (await db.select(db.tracks).get()).single;
    expect(t.id, id);
    expect((t.path, t.kind, t.saved, t.title, t.artist, t.album, t.durationMs), ('stream:youtube:dQw4w9WgXcQ', 2, true, 'Time', 'Pink Floyd', 'Dark Side', 413000));
    expect(t.albumKey, 'stream|pink floyd|dark side');
    expect((t.coverKey, t.hasCover, t.coverSource), (null, false, 0)); // F-1538 sets a cover after saveStream
  });
}
