import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/library/app_trash.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late AppDatabase db;
  late String support, music;
  late Track track;
  var now = DateTime(2026, 1, 1);

  setUp(() async {
    now = DateTime(2026, 1, 1);
    tmp = await Directory.systemTemp.createTemp('trash');
    support = p.join(tmp.path, 'support');
    music = p.join(tmp.path, 'music');
    await Directory(music).create(recursive: true);
    await File(p.join(music, 'Song.mp3')).writeAsString('old-bytes');
    db = AppDatabase(NativeDatabase.memory());
    await TrackRepository(db).upsertBatch([
      TracksCompanion.insert(
        path: p.join(music, 'Song.mp3'),
        title: 'Song',
        albumKey: 'k',
        format: 'mp3',
        sizeBytes: 9,
        mtimeMs: 1,
        addedAt: 1,
        durationMs: const Value(200000),
        bitrateKbps: const Value(96),
      ),
    ]);
    track = (await db.select(db.tracks).get()).single;
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  AppTrash trash() => AppTrash(supportDir: () async => support, db: db, clock: () => now);

  test('put copies, verifies and writes meta.json; list shows it', () async {
    final e = await trash().put(track);
    expect(p.basename(e.dir), '${track.id}-${now.millisecondsSinceEpoch}');
    expect(File(p.join(e.dir, 'meta.json')).existsSync(), isTrue);
    final l = await trash().list();
    expect((l.single.title, l.single.originalPath, l.single.deletedAt), ('Song', track.path, now));
  });

  test('a folder without meta.json (unfinished) is not listed', () async {
    Directory(p.join(support, 'trash', '9-1')).createSync(recursive: true);
    File(p.join(support, 'trash', '9-1', 'a.mp3')).writeAsStringSync('x');
    expect(await trash().list(), isEmpty);
  });

  test('sweep: day 29 stays, day 31 goes; only trash/ and better/; sentinel intact', () async {
    final e = await trash().put(track);
    final temp = File(p.join(support, 'better', 'x.m4a'))..createSync(recursive: true);
    temp.setLastModifiedSync(now);
    final sentinel = File(p.join(support, 'sentinel.txt'))..writeAsStringSync('keep');
    sentinel.setLastModifiedSync(DateTime(2000));
    final other = File(p.join(music, 'Other.mp3'))..writeAsStringSync('keep');
    other.setLastModifiedSync(DateTime(2000));
    expect(await trash().sweep(now.add(const Duration(days: 29))), 0);
    expect(Directory(e.dir).existsSync(), isTrue);
    expect(await trash().sweep(now.add(const Duration(days: 31))), 2);
    expect(Directory(e.dir).existsSync(), isFalse);
    expect(temp.existsSync(), isFalse);
    expect(sentinel.existsSync(), isTrue);
    expect(other.existsSync(), isTrue);
    expect(File(track.path).existsSync(), isTrue);
  });

  test('deleteInside refuses the root itself, outside paths and ..', () async {
    final root = p.join(support, 'trash');
    Directory(root).createSync(recursive: true);
    final out = File(p.join(support, 'sentinel.txt'))..writeAsStringSync('x');
    expect(await deleteInside([root], root), isFalse);
    expect(await deleteInside([root], out.path), isFalse);
    expect(await deleteInside([root], p.join(root, '..', 'sentinel.txt')), isFalse);
    expect(out.existsSync(), isTrue);
    expect(Directory(root).existsSync(), isTrue);
  });

  test('restore on day 5: old file back, old values, new file gone', () async {
    final e = await trash().put(track);
    // simulate a replacement: new file next to the old, row updated, old gone
    File(track.path).deleteSync();
    final nu = File(p.join(music, 'Song.m4a'))..writeAsStringSync('new');
    await (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(
      TracksCompanion(path: Value(nu.path), format: const Value('m4a'), bitrateKbps: const Value(256)),
    );
    now = now.add(const Duration(days: 5));
    final r = await trash().restore(e);
    expect(r.ok, isTrue);
    final t = (await db.select(db.tracks).get()).single;
    expect((t.path, t.format, t.bitrateKbps, t.durationMs), (track.path, 'mp3', 96, 200000));
    expect(await File(track.path).readAsString(), 'old-bytes');
    expect(nu.existsSync(), isFalse);
    expect(await trash().list(), isEmpty);
  });

  test('restore refuses to overwrite another file at the old place', () async {
    final e = await trash().put(track);
    await (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(
      TracksCompanion(path: Value(p.join(music, 'Song.m4a'))),
    );
    File(p.join(music, 'Song.m4a')).writeAsStringSync('new');
    final r = await trash().restore(e);
    expect(r.ok, isFalse);
    expect(await File(track.path).readAsString(), 'old-bytes');
    expect(await trash().list(), hasLength(1));
  });
}
