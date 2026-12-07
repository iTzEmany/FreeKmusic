import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/offline_repository.dart';
import 'package:codecore/services/offline/offline_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// A part whose rename fails (another volume): the store falls back to copy + delete.
class _NoRename extends Fake implements File {
  _NoRename(this._f);
  final File _f;
  @override
  String get path => _f.path;
  @override
  Future<File> rename(String newPath) => throw const FileSystemException('cross-device');
  @override
  Future<File> copy(String newPath) => _f.copy(newPath);
  @override
  Future<FileSystemEntity> delete({bool recursive = false}) => _f.delete();
}

/// Its upsert is slow: a sweep that is not locked out runs in that gap.
class _SlowRepo extends OfflineRepository {
  _SlowRepo(super.db);
  @override
  Future<void> upsert(String key, {required String fileName, required int bytes, required int source}) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return super.upsert(key, fileName: fileName, bytes: bytes, source: source);
  }
}

const k1 = 'youtube:aaaaaaaaaaa', k2 = 'youtube:bbbbbbbbbbb';

void main() {
  late AppDatabase db;
  late Directory tmp, root;
  late OfflineStore store;
  late File sentinel;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    tmp = Directory.systemTemp.createTempSync('off');
    root = Directory(p.join(tmp.path, 'offline'));
    sentinel = File(p.join(tmp.path, 'music.mp3'))..writeAsStringSync('keep me');
    store = OfflineStore(OfflineRepository(db), () async => root);
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  Future<void> put(String key, {String ext = 'm4a', int n = 10}) async {
    final part = File(p.join(tmp.path, 'dl.$ext.part'))..writeAsBytesSync(List.filled(n, 1));
    await store.put(key, part, source: 0);
  }

  test('put then fileFor / usedBytes; remove deletes file and row', () async {
    await put(k1);
    expect(await store.fileFor(k1), isNotNull);
    expect(p.basename((await store.fileFor(k1))!.path), 'youtube_aaaaaaaaaaa.m4a');
    expect(await store.usedBytes(), 10);
    await store.remove(k1);
    expect(await store.fileFor(k1), isNull);
    expect(root.listSync(), isEmpty);
    expect(await store.usedBytes(), 0);
  });

  test('heart removed: the Offline file goes, the library file of the same key and the sentinel stay', () async {
    final lib = File(p.join(tmp.path, 'lib', 'youtube_aaaaaaaaaaa.m4a'))..createSync(recursive: true);
    await put(k1);
    await put(k2);
    await store.reconcile({k2});
    expect(await store.fileFor(k1), isNull);
    expect(await store.fileFor(k2), isNotNull);
    expect(lib.existsSync(), isTrue);
    expect(sentinel.existsSync(), isTrue);
  });

  test('invalid key never touches anything outside offline/ (R115)', () async {
    await put(k1);
    await db.customStatement(
      "INSERT INTO offline_files VALUES ('../music', '../music.mp3', 7, 0, 1), ('youtube:bad', '../music.mp3', 7, 0, 1)",
    );
    expect(await store.fileFor('../music'), isNull);
    await store.remove('../music');
    await store.remove('youtube:bad');
    await store.reconcile({k1});
    expect(sentinel.readAsStringSync(), 'keep me');
    expect(await store.fileFor(k1), isNotNull);
    expect(await store.usedBytes(), 10);
    expect(() => put('../../music'), throwsArgumentError);
  });

  test('a symlink in offline/ is removed itself, its target is not followed (R115)', () async {
    root.createSync(recursive: true);
    Link(p.join(root.path, 'youtube_aaaaaaaaaaa.m4a')).createSync(sentinel.path);
    await db.customStatement("INSERT INTO offline_files VALUES ('$k1', 'youtube_aaaaaaaaaaa.m4a', 7, 0, 1)");
    expect(await store.fileFor(k1), isNull); // not a regular file
    await store.remove(k1);
    expect(sentinel.existsSync(), isTrue);
    expect(root.listSync(), isEmpty);
    Link(p.join(root.path, 'x.m4a')).createSync(sentinel.path);
    await store.clear();
    expect(sentinel.readAsStringSync(), 'keep me');
    expect(root.listSync(), isEmpty);
  }, skip: Platform.isWindows ? 'symlinks need privileges on Windows' : false);

  test('a row naming a path outside the area is dropped without deleting the target', () async {
    await db.customStatement("INSERT INTO offline_files VALUES ('$k1', '${sentinel.path}', 7, 0, 1)");
    await store.remove(k1);
    expect(sentinel.existsSync(), isTrue);
    expect(await store.usedBytes(), 0);
  });

  test('reconcile at start drops rows without file and files without row, not before', () async {
    await put(k1);
    await put(k2);
    File(p.join(root.path, '${k1.replaceAll(':', '_')}.m4a')).deleteSync(); // row without file
    File(p.join(root.path, 'stray.m4a')).writeAsStringSync('x'); // file without row
    await store.reconcile({k1, k2});
    expect(File(p.join(root.path, 'stray.m4a')).existsSync(), isTrue);
    await store.reconcile({k1, k2}, atStart: true);
    expect(File(p.join(root.path, 'stray.m4a')).existsSync(), isFalse);
    expect(await store.usedBytes(), 10);
    expect(await store.fileFor(k2), isNotNull);
    expect(sentinel.existsSync(), isTrue);
  });

  test('clear empties rows and folder', () async {
    await put(k1);
    await put(k2);
    await store.clear();
    expect(await store.usedBytes(), 0);
    expect(root.listSync(), isEmpty);
  });

  test('put falls back to copy when rename fails; the part is gone, the row is there', () async {
    final part = File(p.join(tmp.path, 'dl.m4a.part'))..writeAsBytesSync([1, 2, 3]);
    await store.put(k1, _NoRename(part), source: 0);
    expect(part.existsSync(), isFalse);
    expect(await store.fileFor(k1), isNotNull);
    expect(await store.usedBytes(), 3);
  });

  test('a re-download in another format deletes the old file', () async {
    await put(k1, ext: 'webm');
    await put(k1, ext: 'm4a');
    expect(root.listSync().map((e) => p.basename(e.path)), ['youtube_aaaaaaaaaaa.m4a']);
    expect(await store.usedBytes(), 10);
  });

  test('the sweeps leave a download in flight alone, and reclaim a dead one (R-340)', () async {
    await put(k1);
    final part = File(p.join(root.path, 'youtube_bbbbbbbbbbb.m4a.part'))..writeAsStringSync('x');
    final dl = Directory(p.join(root.path, '.dl-youtube_ccccccccccc-0'))..createSync();
    File(p.join(dl.path, 'x.m4a')).writeAsStringSync('x');
    store.inFlight = 1;
    await store.reconcile({k1}, atStart: true);
    await store.clear();
    expect(part.existsSync() && dl.existsSync(), isTrue);
    expect(await store.fileFor(k1), isNull);
    store.inFlight = 0;
    await store.reconcile({}, atStart: true);
    expect(part.existsSync() || dl.existsSync(), isFalse, reason: 'start-up sweep');
    part.writeAsStringSync('x');
    dl.createSync();
    await store.clear();
    expect(part.existsSync() || dl.existsSync(), isFalse, reason: 'Svuota');
    expect(sentinel.existsSync(), isTrue);
  });

  test('the lock: a slow put and a start-up reconcile do not interleave', () async {
    final slow = _SlowRepo(db);
    final s = OfflineStore(slow, () async => root);
    final part = File(p.join(tmp.path, 'dl.m4a.part'))..writeAsBytesSync(List.filled(10, 1));
    await Future.wait([s.put(k1, part, source: 0), s.reconcile({k1}, atStart: true)]);
    expect(await s.fileFor(k1), isNotNull, reason: 'the sweep saw the file before its row');
  });

  test('a row named ../music.mp3 has no file', () async {
    await OfflineRepository(db).upsert(k1, fileName: '../music.mp3', bytes: 7, source: 0);
    expect(await store.fileFor(k1), isNull);
    expect(sentinel.readAsStringSync(), 'keep me');
  });

  test('a put overlapping a reconcile at start keeps the new file and its row', () async {
    final part = File(p.join(tmp.path, 'dl.m4a.part'))..writeAsBytesSync(List.filled(10, 1));
    final a = store.put(k1, part, source: 0);
    final b = store.reconcile({k1}, atStart: true);
    await Future.wait([a, b]);
    expect(await store.fileFor(k1), isNotNull);
    expect(await store.usedBytes(), 10);
  });

  test('a root that is a symlink, or not named offline, is not swept', () async {
    final real = Directory(p.join(tmp.path, 'real'))..createSync();
    final inside = File(p.join(real.path, 'a.m4a'))..writeAsStringSync('x');
    Link(root.path).createSync(real.path);
    await store.clear();
    await store.reconcile({}, atStart: true);
    expect(inside.existsSync(), isTrue);
    final other = OfflineStore(OfflineRepository(db), () async => tmp);
    await other.clear();
    await other.reconcile({}, atStart: true);
    expect(sentinel.existsSync(), isTrue);
  }, skip: Platform.isWindows ? 'symlinks need privileges on Windows' : false);

  test('start-up sweep also takes the link of a row dropped in the same call', () async {
    await OfflineRepository(db).upsert(k1, fileName: 'youtube_aaaaaaaaaaa.m4a', bytes: 1, source: 0);
    root.createSync(recursive: true);
    final link = Link(p.join(root.path, 'youtube_aaaaaaaaaaa.m4a'))..createSync(sentinel.path);
    await store.reconcile({k1}, atStart: true);
    expect(FileSystemEntity.typeSync(link.path, followLinks: false), FileSystemEntityType.notFound);
    expect(sentinel.existsSync(), isTrue);
  }, skip: Platform.isWindows ? 'symlinks need privileges on Windows' : false);
}
