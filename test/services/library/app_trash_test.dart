import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/library/app_trash.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/temp_dir.dart';
import 'package:path/path.dart' as p;
import 'package:codecore/data/repositories/track_write_repository.dart';

void main() {
  late Directory tmp;
  late AppDatabase db;
  late String support, music;
  late Track track;
  var now = DateTime.fromMillisecondsSinceEpoch(DateTime.now().millisecondsSinceEpoch);

  setUp(() async {
    now = DateTime.fromMillisecondsSinceEpoch(DateTime.now().millisecondsSinceEpoch);
    tmp = tempDir('trash_');
    support = p.join(tmp.path, 'support');
    music = p.join(tmp.path, 'music');
    await Directory(music).create(recursive: true);
    await File(p.join(music, 'Song.mp3')).writeAsString('old-bytes');
    db = AppDatabase(NativeDatabase.memory());
    await TrackWriteRepository(db).upsertBatch([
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

  test('sweep: day 30 goes (boundary), a minute before day 30 stays', () async {
    final e = await trash().put(track);
    final edge = now.add(const Duration(days: 30));
    expect(await trash().sweep(edge.subtract(const Duration(minutes: 5))), 0);
    expect(Directory(e.dir).existsSync(), isTrue);
    expect(await trash().sweep(edge.add(const Duration(minutes: 5))), 1);
  });

  test('sweep: a wrong clock in meta.json never destroys a fresh entry; a future date is ignored (the folder age counts)', () async {
    final e = await trash().put(track);
    final meta = File(p.join(e.dir, 'meta.json'));
    Future<void> stamp(Object ms) async {
      final m = jsonDecode(meta.readAsStringSync()) as Map<String, dynamic>;
      m['deletedAtMs'] = ms;
      meta.writeAsStringSync(jsonEncode(m));
    }

    await stamp(DateTime(2000).millisecondsSinceEpoch); // folder is fresh
    expect(await trash().sweep(now), 0);
    await stamp(now.add(const Duration(days: 400)).millisecondsSinceEpoch); // future
    expect(await trash().sweep(now.add(const Duration(days: 10))), 0);
    expect(await trash().sweep(now.add(const Duration(days: 31))), 1); // aged by its folder, not kept forever
  });

  test('two puts in the same millisecond keep two folders', () async {
    final a = await trash().put(track);
    final b = await trash().put(track);
    expect(a.dir, isNot(b.dir));
    expect(await trash().list(), hasLength(2));
  });

  test('deleteInside refuses a path through a linked folder that leads outside', () async {
    final root = p.join(support, 'trash');
    Directory(root).createSync(recursive: true);
    final outside = Directory(p.join(tmp.path, 'outside'))..createSync();
    final victim = File(p.join(outside.path, 'victim.mp3'))..writeAsStringSync('x');
    Link(p.join(root, 'lnk')).createSync(outside.path);
    expect(await deleteInside([root], p.join(root, 'lnk', 'victim.mp3')), isFalse);
    expect(victim.existsSync(), isTrue);
  }, skip: Platform.isWindows ? 'symlinks need privileges on Windows' : false);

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

  test('restore: the new file goes through the injected delete; a refusal changes nothing', () async {
    final e = await trash().put(track);
    File(track.path).deleteSync();
    final nu = File(p.join(music, 'Song.m4a'))..writeAsStringSync('new');
    await (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(
      TracksCompanion(path: Value(nu.path), format: const Value('m4a'), bitrateKbps: const Value(256)),
    );
    final refusing = AppTrash(
      supportDir: () async => support,
      db: db,
      deleteFile: (_) async => throw const FileSystemException('refused'),
      deleteOld: (_) async => const [],
    );
    final r = await refusing.restore(e);
    expect(r.cause, ReplaceCause.deleteRefused);
    expect(nu.existsSync(), isTrue);
    expect(File(track.path).existsSync(), isFalse); // the old file did not come back beside the new one
    expect(File('${track.path}.restore').existsSync(), isFalse);
    expect((await db.select(db.tracks).get()).single.path, nu.path);
    expect(await trash().list(), hasLength(1));
    final asked = <String>[];
    final viaDialog = AppTrash(
      supportDir: () async => support,
      db: db,
      deleteFile: (_) async => throw const FileSystemException('refused'),
      deleteOld: (paths) async {
        asked.addAll(paths);
        for (final x in paths) {
          File(x).deleteSync();
        }
        return paths;
      },
    );
    expect((await viaDialog.restore(e)).ok, isTrue);
    expect(asked, [nu.path]);
    expect((await db.select(db.tracks).get()).single.path, track.path);
  });

  test('restore with no row (track deleted meanwhile): refused, no file written, entry kept', () async {
    final e = await trash().put(track);
    File(track.path).deleteSync();
    await db.delete(db.tracks).go();
    final r = await trash().restore(e);
    expect(r.cause, ReplaceCause.io);
    expect(File(track.path).existsSync(), isFalse);
    expect(await trash().list(), hasLength(1));
  });

  test('restore through publishAs: old file published first, then the new one deleted; a refusal removes the old again', () async {
    final e = await trash().put(track);
    File(track.path).deleteSync();
    final nu = File(p.join(music, 'Song.m4a'))..writeAsStringSync('new');
    await (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(TracksCompanion(path: Value(nu.path)));
    final log = <String>[];
    Future<String?> pub(String src, String dest) async {
      log.add('publish ${p.basename(dest)}');
      File(dest).writeAsStringSync(File(src).readAsStringSync());
      return dest;
    }

    final refusing = AppTrash(
      supportDir: () async => support,
      db: db,
      publishAs: pub,
      deleteFile: (x) async => throw const FileSystemException('refused'),
      deleteOld: (_) async => const [],
    );
    expect((await refusing.restore(e)).cause, ReplaceCause.deleteRefused);
    expect(nu.existsSync(), isTrue);
    expect(File(track.path).existsSync(), isTrue); // the dialog also refused for the published copy ...
    // ... so only the new file is the one still referenced by the row
    expect((await db.select(db.tracks).get()).single.path, nu.path);
    File(track.path).deleteSync();
    log.clear();
    final ok = AppTrash(supportDir: () async => support, db: db, publishAs: pub);
    expect((await ok.restore(e)).ok, isTrue);
    expect(log, ['publish Song.mp3']);
    expect(await File(track.path).readAsString(), 'old-bytes');
    expect(nu.existsSync(), isFalse);
    expect((await db.select(db.tracks).get()).single.path, track.path);
  });

  test('restore when another row owns the old path: refused, no partial file', () async {
    final e = await trash().put(track);
    File(track.path).deleteSync();
    await (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(
      TracksCompanion(path: Value(p.join(music, 'Song.m4a'))),
    );
    await TrackWriteRepository(db).upsertBatch([
      TracksCompanion.insert(path: track.path, title: 'X', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1),
    ]);
    final r = await trash().restore(e);
    expect(r.ok, isFalse);
    expect(File('${track.path}.restore').existsSync(), isFalse);
    expect(await trash().list(), hasLength(1));
  });

  Future<AppTrashEntry> replaceAway({int newDuration = 205000, bool trimmed = true}) async {
    if (trimmed) {
      await (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(
        const TracksCompanion(trimStartMs: Value(10000), trimEndMs: Value(150000), trimUpdatedAt: Value(5)),
      );
      track = (await db.select(db.tracks).get()).single;
    }
    final e = await trash().put(track);
    File(track.path).deleteSync();
    final nu = File(p.join(music, 'Song.m4a'))..writeAsStringSync('new');
    // what the replacement does: new file and length, the policy drops the trim
    await (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(
      TracksCompanion(
        path: Value(nu.path),
        format: const Value('m4a'),
        durationMs: Value(newDuration),
        trimStartMs: const Value(null),
        trimEndMs: const Value(null),
      ),
    );
    return e;
  }

  test('restore gives the old file its trim back, in one write with the row', () async {
    final e = await replaceAway();
    expect((await trash().list()).single.meta['trimStartMs'], 10000);
    final r = await trash().restore(e);
    expect((r.ok, r.trimDropped), (true, false));
    final t = (await db.select(db.tracks).get()).single;
    expect((t.durationMs, t.trimStartMs, t.trimEndMs), (200000, 10000, 150000));
  });

  test('restore of an entry from before the trim runs the policy (+5 s on the current row drops it)', () async {
    final e = await replaceAway(trimmed: false);
    await (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(
      const TracksCompanion(durationMs: Value(210000), trimStartMs: Value(20000), trimEndMs: Value(100000)),
    );
    final meta = File(p.join(e.dir, 'meta.json'));
    final m = jsonDecode(meta.readAsStringSync()) as Map<String, dynamic>
      ..remove('trimStartMs')
      ..remove('trimEndMs');
    meta.writeAsStringSync(jsonEncode(m));
    final old = (await trash().list()).single;
    final r = await trash().restore(old);
    expect((r.ok, r.trimDropped), (true, true));
    final t = (await db.select(db.tracks).get()).single;
    expect((t.durationMs, t.trimStartMs, t.trimEndMs), (200000, null, null));
  });
}
