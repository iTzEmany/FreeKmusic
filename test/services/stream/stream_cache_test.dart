import 'dart:async';
import 'dart:io';

import 'package:codecore/services/stream/stream_cache.dart';
import 'package:codecore/data/repositories/stream_key.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import '../../support/temp_dir.dart';

const _mb = 1024 * 1024;

void main() {
  volumeTests();
  late Directory root;
  late Directory dir;

  setUp(() async {
    root = tempDir('stream_cache_test');
    dir = Directory(p.join(root.path, 'stream_cache'));
  });

  Future<File> part(String name, int mb) async =>
      File(p.join(root.path, '$name.part'))..writeAsBytesSync(List.filled(mb * _mb, 1));

  StreamCache cache({int limit = 10 * _mb, Future<void> Function(File)? delete}) =>
      StreamCache(dir, limitBytes: limit, freeSpace: () async => null, delete: delete);

  test('key helpers round-trip and reject other paths', () {
    expect(streamPathOf('youtube:abc'), 'stream:youtube:abc');
    expect(keyOfStreamPath('stream:youtube:abc'), 'youtube:abc');
    expect(keyOfStreamPath('/music/a.mp3'), isNull);
    expect(keyOfStreamPath('stream:youtube:abc#cc-ep=7'), 'youtube:abc');
    expect(streamFileName('youtube:abc'), 'youtube_abc');
  });

  // Puts [mb] MB as [key] and stamps its last use, so LRU order is deterministic.
  Future<void> add(StreamCache c, String key, int mb, int age) async {
    final f = await c.put(key, await part('${streamFileName(key)}.m4a', mb));
    await f.setLastModified(DateTime(2026, 1, 1).add(Duration(minutes: age)));
  }

  test('213.2 F-1316: put does not stat the whole folder', () async {
    final c = cache(limit: 100 * _mb);
    await c.open();
    for (var i = 0; i < 20; i++) {
      await c.put('a:$i', await part('a_$i.m4a', 0), trim: false);
    }
    var stats = 0;
    await IOOverrides.runZoned(() async {
      await c.put('a:new', await part('a_new.m4a', 0), trim: false);
      await c.fileFor('a:7');
    }, stat: (path) {
      stats++;
      return Zone.root.run(() => FileStat.stat(path));
    });
    expect(stats, lessThan(5), reason: 'was one stat per file of the folder');
  });

  test('213.2 F-1317: concurrent puts of one key leave one intact file', () async {
    final removed = <String>[];
    final c = cache(limit: 100 * _mb, delete: (f) async {
      removed.add(p.basename(f.path));
      await f.delete();
    });
    await c.open();
    final pa = await part('x_a.m4a', 1);
    final pb = File(p.join(root.path, 'x_b.m4a.part'))..writeAsBytesSync(List.filled(_mb, 2));
    final fs = await Future.wait([c.put('y:1', pa, trim: false), c.put('y:1', pb, trim: false)]);
    expect(fs[0].path, fs[1].path);
    final pc = File(p.join(root.path, 'x_c.m4a.part'))..writeAsBytesSync(List.filled(_mb, 3));
    await c.put('y:1', pc, trim: false); // again, now that the file exists
    expect(removed.where((n) => !n.endsWith('.part')), isEmpty, reason: 'a finished file is never replaced by an equal one');
    expect(fs[0].existsSync(), isTrue);
    expect(dir.listSync().whereType<File>().length, 1, reason: 'no .part or copy left behind');
    expect(await c.fileFor('y:1'), isNotNull);
  });

  test('213 fix: a pin never expires, however long it is held', () async {
    final c = cache(limit: 3 * _mb);
    await c.open();
    c.pin('a:1'); // held by the queue, e.g. paused overnight
    await add(c, 'a:1', 2, 1);
    await add(c, 'a:2', 2, 2);
    await c.evict();
    await add(c, 'a:3', 2, 3);
    expect(await c.fileFor('a:1'), isNotNull);
    expect(c.isPinned('a:1'), isTrue);
  });

  // Breaker P1-P10 (213) and the per-key put fixes: bytes-sized parts, no MB.
  var seq = 0;
  File bytesPart(String ext, int bytes) =>
      File(p.join(root.path, 'p${seq++}.$ext.part'))..writeAsBytesSync(List.filled(bytes, 1));
  List<File> files() => dir.listSync().whereType<File>().where((f) => !f.path.endsWith('.part')).toList();
  StreamCache small({int limit = 1000, Future<void> Function(File)? delete, Future<int?> Function()? free}) =>
      StreamCache(dir, limitBytes: limit, freeSpace: free ?? () async => null, delete: delete);

  test('P1 concurrent puts of one key with different extensions leave one file', () async {
    final c = small();
    await c.open();
    await Future.wait([c.put('y:1', bytesPart('m4a', 5), trim: false), c.put('y:1', bytesPart('webm', 6), trim: false)]);
    expect(files().length, 1);
    expect(await c.fileFor('y:1'), isNotNull);
  });

  test('P2 a put issued while an earlier chained put runs still waits for it', () async {
    final c = small();
    await c.open();
    final a = c.put('y:1', bytesPart('m4a', 5), trim: false);
    final b = c.put('y:1', bytesPart('webm', 6), trim: false);
    await a;
    final d = c.put('y:1', bytesPart('opus', 7), trim: false);
    await Future.wait([b, d]);
    expect(files().length, 1);
  });

  test('218 F-1332: concurrent puts of other keys over the limit trim to it and leave the index true', () async {
    final c = small(limit: 1000);
    await c.open();
    final keys = [for (var i = 0; i < 6; i++) 'c:$i'];
    final futures = [for (final k in keys) c.put(k, bytesPart('m4a', 400))];
    final put = await Future.wait(futures);
    expect(put, hasLength(keys.length));
    final onDisk = files();
    expect(onDisk.fold<int>(0, (s, f) => s + f.lengthSync()), lessThanOrEqualTo(1000));
    expect(c.usedBytes, lessThanOrEqualTo(1000));
    // The index agrees with the folder for every key: no ghost entry, no orphan file.
    for (final k in keys) {
      final f = await c.fileFor(k);
      expect(f != null, onDisk.any((d) => d.path == p.join(dir.path, '${streamFileName(k)}.m4a')), reason: k);
    }
  });

  test('P3 same key and extension, other size: the new file wins', () async {
    final c = small();
    await c.open();
    await c.put('a:1', bytesPart('m4a', 5), trim: false);
    final f = await c.put('a:1', bytesPart('m4a', 9), trim: false);
    expect(await f.length(), 9);
    expect(files().single.lengthSync(), 9);
  });

  test('P4 expire never deletes a pinned file', () async {
    final c = small();
    await c.open();
    final f = await c.put('ep:1', bytesPart('mp3', 5), trim: false);
    await f.setLastModified(DateTime(2020));
    c.pin('ep:1');
    expect(await c.expire(DateTime(2025), stemPrefix: 'ep_'), 0);
    expect(f.existsSync(), isTrue);
  });

  test('P5 expire only touches the prefix', () async {
    final c = small();
    await c.open();
    for (final k in ['ep:1', 'other:1']) {
      final f = await c.put(k, bytesPart('mp3', 5), trim: false);
      await f.setLastModified(DateTime(2020));
    }
    expect(await c.expire(DateTime(2025), stemPrefix: 'ep_'), 1);
    expect(files().map((f) => p.basename(f.path)), ['other_1.mp3']);
  });

  test('P6 the same-size shortcut leaves no .part behind', () async {
    final c = small();
    await c.open();
    await c.put('a:1', bytesPart('m4a', 5), trim: false);
    final dup = bytesPart('m4a', 5);
    await c.put('a:1', dup, trim: false);
    expect(dup.existsSync(), isFalse);
  });

  test('P7 an evict that fails does not poison the next one', () async {
    var calls = 0;
    final c = small(limit: 5, free: () async {
      if (calls++ == 0) throw StateError('df broke');
      return null;
    });
    await c.open();
    await c.put('a:1', bytesPart('m4a', 10), trim: false);
    await expectLater(c.evict(), throwsStateError);
    await c.evict();
    expect(files(), isEmpty);
  });

  test('P8 a file already gone when deleted counts as evicted', () async {
    final gone = <String>[];
    final c = small(limit: 12, delete: (f) async {
      await f.delete();
      throw PathNotFoundException(f.path, const OSError('gone', 2));
    });
    await c.open();
    await c.put('a:1', bytesPart('m4a', 10), trim: false);
    await c.put('a:2', bytesPart('m4a', 10), trim: false);
    c.onEvicted = (f) => gone.add(p.basename(f.path));
    await c.evict();
    expect(gone.length, 1);
    expect(c.usedBytes, 10);
  });

  test('P9 expire re-measures', () async {
    final c = small();
    await c.open();
    final f = await c.put('ep:1', bytesPart('mp3', 5), trim: false);
    await f.setLastModified(DateTime(2020));
    await c.put('ep:2', bytesPart('mp3', 7), trim: false);
    await c.measure();
    expect(c.usedBytes, 12);
    await c.expire(DateTime(2025), stemPrefix: 'ep_');
    expect(c.usedBytes, 7);
  });

  test('P10 unpin releases one pin at a time', () async {
    final c = small();
    await c.open();
    c.pin('a:1');
    c.pin('a:1');
    c.unpin('a:1');
    expect(c.isPinned('a:1'), isTrue);
    c.unpin('a:1');
    expect(c.isPinned('a:1'), isFalse);
  });

  test('213 fix: the same-size shortcut counts as a use, so the file is not the next LRU victim', () async {
    final c = small(limit: 15);
    await c.open();
    final old = await c.put('a:1', bytesPart('m4a', 10), trim: false);
    await old.setLastModified(DateTime(2020));
    await c.put('a:1', bytesPart('m4a', 10), trim: false);
    expect(old.lastModifiedSync().year, greaterThan(2020));
    final other = await c.put('a:2', bytesPart('m4a', 10), trim: false);
    await other.setLastModified(DateTime(2021));
    await c.evict();
    expect(await c.fileFor('a:1'), isNotNull, reason: 'a:2 is the older use now');
    expect(await c.fileFor('a:2'), isNull);
  });

  test('213 fix: a re-put whose part vanished keeps the good file', () async {
    final c = small();
    await c.open();
    await c.put('a:1', bytesPart('m4a', 5), trim: false);
    final gone = bytesPart('m4a', 9)..deleteSync();
    await expectLater(c.put('a:1', gone, trim: false), throwsA(isA<FileSystemException>()));
    expect(files().single.lengthSync(), 5);
    expect(await c.fileFor('a:1'), isNotNull);
  });

  test('213 fix: a failed removal of the old file fails the put and keeps one file', () async {
    final c = small(delete: (f) => throw const FileSystemException('busy'));
    await c.open();
    await c.put('a:1', bytesPart('m4a', 5), trim: false);
    final next = bytesPart('m4a', 9);
    await expectLater(c.put('a:1', next, trim: false), throwsA(isA<FileSystemException>()));
    expect(files().length, 1);
    expect(files().single.lengthSync(), 5);
    expect(next.existsSync(), isTrue, reason: 'the new part is left for the caller');
    expect(await c.fileFor('a:1'), isNotNull);
  });

  test('213 fix: a legacy copy with another extension is replaced, not left invisible', () async {
    final c = small();
    await c.open();
    File(p.join(dir.path, 'a_1.webm')).writeAsBytesSync(List.filled(4, 1));
    final f = await c.put('a:1', bytesPart('m4a', 6), trim: false);
    expect(files().map((x) => x.path), [f.path]);
  });

  test('175.4: eviction and clear never touch a sibling offline/ folder', () async {
    final off = File(p.join(root.path, 'offline', 'youtube_o.m4a'))..createSync(recursive: true);
    off.writeAsBytesSync(List.filled(6 * _mb, 1));
    final c = cache(limit: 3 * _mb);
    await c.open();
    await add(c, 'youtube:a', 2, 1);
    await add(c, 'youtube:b', 2, 2);
    await c.evict();
    await c.clear();
    expect(off.existsSync(), isTrue);
    expect(c.usedBytes, 0, reason: 'the Offline file does not count in the cache');
  });

  test('4 files of 4 MB at a 10 MB limit: oldest goes, pinned stays', () async {
    final c = cache();
    await c.open();
    c.pin('a:1'); // the oldest, but playing
    for (var i = 1; i <= 4; i++) {
      await add(c, 'a:$i', 4, i);
    }
    expect(c.usedBytes, lessThanOrEqualTo(10 * _mb));
    expect(await c.fileFor('a:1'), isNotNull);
    expect(await c.fileFor('a:2'), isNull);
    expect(await c.fileFor('a:4'), isNotNull);
  });

  test('over the limit a non-favourite goes first, a favourite only when nothing else is left', () async {
    final c = cache()..keepLonger = () async => {'a:1'};
    await c.open();
    await add(c, 'a:1', 4, 1); // oldest, but a favourite
    await add(c, 'a:2', 4, 2);
    await add(c, 'a:3', 4, 3);
    expect(await c.fileFor('a:1'), isNotNull);
    expect(await c.fileFor('a:2'), isNull);
    c.limitBytes = 3 * _mb;
    await c.evict();
    expect(await c.fileFor('a:1'), isNull);
  });

  test('a keepLonger that throws falls back to plain LRU, and the cache still trims', () async {
    final c = cache()..keepLonger = () async => throw StateError('db closed');
    await c.open();
    for (var i = 1; i <= 4; i++) {
      await add(c, 'a:$i', 4, i);
    }
    expect(c.usedBytes, lessThanOrEqualTo(10 * _mb));
    expect(await c.fileFor('a:1'), isNull);
  });

  test('without pins the least recently used file goes', () async {
    final c = cache();
    await c.open();
    await add(c, 'a:1', 4, 1);
    await add(c, 'a:2', 4, 2);
    await (await c.fileFor('a:1'))!.setLastModified(DateTime(2026, 2, 1));
    await c.put('a:3', await part('a_3', 4));
    expect(await c.fileFor('a:2'), isNull);
    expect(await c.fileFor('a:1'), isNotNull);
  });

  test('put keeps the extension and replaces the same key', () async {
    final c = cache();
    await c.open();
    await add(c, 'a:1', 1, 1);
    final f = await c.put('a:1', await part('a_1.webm', 1));
    expect(p.extension(f.path), '.webm');
    expect((await c.fileFor('a:1'))!.path, f.path);
    expect(dir.listSync().length, 1);
  });

  test('a pinned key with an extension survives eviction; pins count', () async {
    final c = cache(limit: 1 * _mb);
    await c.open();
    c.pin('a:1');
    c.pin('a:1');
    await add(c, 'a:1', 2, 1); // bigger than the limit, still kept
    c.unpin('a:1');
    await c.evict();
    expect(p.extension((await c.fileFor('a:1'))!.path), '.m4a');
    c.unpin('a:1');
    await c.evict();
    expect(await c.fileFor('a:1'), isNull);
  });

  test('put never evicts the file it just added, even below the margin', () async {
    final c = StreamCache(dir, limitBytes: 100 * _mb, freeSpace: () async => 0);
    await c.open();
    File(p.join(dir.path, 'old_1.m4a'))..createSync(recursive: true)..writeAsBytesSync([1]);
    await c.put('a:1', await part('a_1.m4a', 1));
    expect(await c.fileFor('a:1'), isNotNull);
    expect(File(p.join(dir.path, 'old_1.m4a')).existsSync(), isFalse);
  });

  test('evict measures the folder before computing the limit', () async {
    // Free space shrinks as the folder grows: free = 600 MB - folder size.
    late StreamCache c;
    c = StreamCache(dir, limitBytes: 100 * _mb, freeSpace: () async {
      var used = 0;
      for (final e in dir.listSync()) {
        if (e is File) used += e.lengthSync();
      }
      return 600 * _mb - used;
    });
    await c.open();
    File(p.join(dir.path, 'x_1.m4a'))..createSync(recursive: true)..writeAsBytesSync(List.filled(2 * _mb, 1));
    // c.usedBytes is stale (0); fresh limit = (600-2) + 2 - 500 = 100 MB, so nothing is evicted.
    await c.evict();
    expect(c.usedBytes, 2 * _mb);
    expect(await c.fileFor('x:1'), isNotNull);
  });

  test('free space minus the margin lowers the limit', () async {
    final c = StreamCache(dir, limitBytes: 100 * _mb, freeSpace: () async => StreamCache.freeMargin + 3 * _mb);
    await c.open();
    expect(await c.effectiveLimit(), 3 * _mb);
  });

  test('open deletes .part files and measures the rest', () async {
    await dir.create(recursive: true);
    File(p.join(dir.path, 'x.part')).writeAsBytesSync([1, 2, 3]);
    File(p.join(dir.path, 'a_1')).writeAsBytesSync([1, 2]);
    File(p.join(dir.path, '.dl-a_1', 'y.m4a'))
      ..createSync(recursive: true)
      ..writeAsBytesSync([1]);
    final c = cache();
    await c.open();
    expect(File(p.join(dir.path, 'x.part')).existsSync(), isFalse);
    expect(Directory(p.join(dir.path, '.dl-a_1')).existsSync(), isFalse);
    expect(c.usedBytes, 2);
  });

  test('clear(keep) leaves only the kept key', () async {
    final c = cache();
    await c.open();
    await c.put('a:1', await part('a1', 1));
    await c.put('a:2', await part('a2', 1));
    c.pin('a:3');
    await c.put('a:3', await part('a_3', 1));
    await c.clear(keep: {'a:2'});
    expect(await c.fileFor('a:1'), isNull);
    expect(await c.fileFor('a:2'), isNotNull);
    expect(await c.fileFor('a:3'), isNotNull); // pinned
    expect(c.usedBytes, 2 * _mb);
  });

  test('a file that cannot be deleted is kept, then retried at the next evict', () async {
    var fail = true;
    final c = cache(limit: 1 * _mb, delete: (f) async {
      if (fail) throw const FileSystemException('in use');
      await f.delete();
    });
    await c.open();
    await c.put('a:1', await part('a1', 2));
    expect(await c.fileFor('a:1'), isNotNull);
    expect(c.usedBytes, 2 * _mb);
    fail = false;
    await c.evict();
    expect(await c.fileFor('a:1'), isNull);
    expect(c.usedBytes, 0);
  });

  test('effectiveLimit counts the cache bytes as free space', () async {
    final c = StreamCache(dir, limitBytes: 100 * _mb, freeSpace: () async => StreamCache.freeMargin + 3 * _mb);
    await c.open();
    expect(await c.effectiveLimit(2 * _mb), 5 * _mb);
  });

  test('a cache exactly at the limit evicts nothing', () async {
    final c = cache(limit: 4 * _mb);
    await c.open();
    await add(c, 'a:1', 2, 1);
    await add(c, 'a:2', 2, 2);
    await c.evict();
    expect(await c.fileFor('a:1'), isNotNull);
    expect(await c.fileFor('a:2'), isNotNull);
  });

  test('a .part file is neither measured nor evicted', () async {
    final c = cache(limit: 10 * _mb);
    await c.open();
    await add(c, 'a:1', 1, 1);
    final stray = File(p.join(dir.path, 'x.m4a.part'))..writeAsBytesSync(List.filled(20 * _mb, 1));
    await c.evict();
    expect(c.usedBytes, 1 * _mb);
    expect(await c.measure(), 1 * _mb);
    expect(await c.fileFor('a:1'), isNotNull);
    expect(stray.existsSync(), isTrue);
  });

  test('put without trim keeps everything; evict reports what it deletes', () async {
    final c = cache(limit: 1 * _mb);
    await c.open();
    final gone = <String>[];
    c.onEvicted = (f) => gone.add(p.basename(f.path));
    await add(c, 'a:0', 2, 0); // older, unpinned: a trimming put would evict it
    gone.clear();
    await c.put('a:1', await part('a1.m4a', 2), trim: false);
    expect(await c.fileFor('a:0'), isNotNull);
    expect(await c.fileFor('a:1'), isNotNull);
    expect(gone, isEmpty);
    await c.evict();
    expect(gone.first, 'a_0.m4a'); // least recently used first
  });

  test('fileFor follows put, evict and clear', () async {
    final c = cache();
    await c.open();
    await add(c, 'a:1', 1, 1);
    await add(c, 'a:2', 1, 2);
    expect(await c.fileFor('a:1'), isNotNull);
    c.limitBytes = 1 * _mb;
    await c.evict(); // drops a:1, the oldest
    expect(await c.fileFor('a:1'), isNull);
    expect(await c.fileFor('a:2'), isNotNull);
    await c.clear();
    expect(await c.fileFor('a:2'), isNull);
  });

  test('a file deleted behind the cache back: fileFor is null and touch does not throw', () async {
    final c = cache();
    final f = await c.put('a:1', await part('a_1.m4a', 1));
    expect(await c.fileFor('a:1'), isNotNull); // index is warm
    f.deleteSync();
    expect(await c.fileFor('a:1'), isNull);
    await c.touch('a:1');
    // touch racing with the deletion
    final g = await c.put('a:2', await part('a_2.m4a', 1));
    await c.fileFor('a:2');
    g.deleteSync();
    await c.touch('a:2');
  });
}

void volumeTests() {
  test('usableVolume: an unwritable volume falls back to the internal cache', () async {
    final root = tempDir('vol_test');
    final file = File(p.join(root.path, 'a_file'))..writeAsStringSync('x');
    // A path below a plain file can never be created.
    expect(await StreamCache.usableVolume(p.join(file.path, 'sd')), '');
    expect(await StreamCache.usableVolume(root.path), root.path);
    expect(await StreamCache.usableVolume(''), '');
    // chmod 000 cannot make a folder unlistable on Windows.
    if (Platform.isWindows) return;
    // Exists but cannot be listed (sdcardfs errno 13 on the Mi A3).
    final sd = Directory(p.join(root.path, 'sd', 'stream_cache'))..createSync(recursive: true);
    Process.runSync('chmod', ['000', sd.path]);
    addTearDown(() => Process.runSync('chmod', ['755', sd.path]));
    expect(await StreamCache.usableVolume(p.join(root.path, 'sd')), '');
  });
}
