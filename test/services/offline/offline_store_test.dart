import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/offline_repository.dart';
import 'package:codecore/services/offline/offline_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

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
  });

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
}
