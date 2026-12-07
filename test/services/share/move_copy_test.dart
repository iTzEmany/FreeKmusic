import 'dart:io';

import 'package:codecore/services/share/move_client.dart';
import 'package:codecore/services/share/move_copy.dart';
import 'package:codecore/services/share/move_journal.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late String music, pod;
  final data = <int, List<int>>{};
  var lie = <int>{};
  int? free;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('move-copy');
    music = p.join(tmp.path, 'Music');
    pod = p.join(tmp.path, 'pod');
    data.clear();
    lie = {};
    free = null;
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  MoveManifest manifest(
    List<(int, String, List<int>)> fs,
    List<String> folders, {
    int? sizeOf,
  }) {
    for (var i = 0; i < fs.length; i++) {
      data[i] = fs[i].$3;
    }
    return MoveManifest(
      schemaVersion: 1,
      appVersion: '1',
      flavor: 'full',
      folders: folders,
      files: [
        for (var i = 0; i < fs.length; i++)
          MoveFile(
            n: i,
            folder: fs[i].$1,
            relPath: fs[i].$2,
            size: sizeOf ?? fs[i].$3.length,
          ),
      ],
    );
  }

  MoveCopy copy({void Function(int n)? onOpen}) => MoveCopy(
    sha: (n) async =>
        lie.contains(n) ? '00' : sha256.convert(data[n]!).toString(),
    openFile: (n) {
      onOpen?.call(n);
      final b = data[n]!;
      return Stream.fromIterable([
        b.sublist(0, b.length ~/ 2),
        b.sublist(b.length ~/ 2),
      ]);
    },
    musicRoot: music,
    podcastsDir: pod,
    freeSpace: (_) async => free,
  );

  test('3 files in 2 folders: same layout and equal sha256 (R-370)', () async {
    final m = manifest(
      [
        (0, 'a.mp3', List.generate(1000, (i) => i % 251)),
        (0, 'sub/b.mp3', List.generate(500, (i) => i % 7)),
        (1, 'c.mp3', List.generate(77, (i) => i)),
      ],
      ['/old/Rock', 'C:\\Music\\Jazz'],
    );
    final progress = <int>[];
    final r = await copy().run(m, onProgress: (d, t, f) => progress.add(d));
    expect(r.copied.length, 3);
    expect(File(p.join(music, 'Rock', 'a.mp3')).readAsBytesSync(), data[0]);
    expect(
      sha256.convert(
        File(p.join(music, 'Rock', 'sub', 'b.mp3')).readAsBytesSync(),
      ),
      sha256.convert(data[1]!),
    );
    expect(File(p.join(music, 'Jazz', 'c.mp3')).existsSync(), isTrue);
    expect(progress.last, m.totalBytes);
    expect(
      tmp.listSync(recursive: true).where((e) => e.path.endsWith('.part')),
      isEmpty,
    );
  });

  test('one folder goes to the music root, podcasts to their dir', () async {
    final m = MoveManifest(
      schemaVersion: 1,
      appVersion: '1',
      flavor: 'full',
      folders: ['/old/M', '/old/pod'],
      files: const [
        MoveFile(n: 0, folder: 0, relPath: 'a.mp3', size: 2),
        MoveFile(n: 1, folder: 1, relPath: 'e.mp3', size: 2, podcast: true),
      ],
    );
    data[0] = [1, 2];
    data[1] = [3, 4];
    expect(MoveCopy.plan(m, musicRoot: music, podcastsDir: pod), {
      '/old/M': music,
      '/old/pod': pod,
    });
    await copy().run(m);
    expect(
      File(p.join(music, 'a.mp3')).existsSync() &&
          File(p.join(pod, 'e.mp3')).existsSync(),
      isTrue,
    );
  });

  test('same last segment gets a suffix', () {
    final m = MoveManifest(
      schemaVersion: 1,
      appVersion: '1',
      flavor: 'x',
      folders: ['/a/Music', '/b/music'],
      files: const [
        MoveFile(n: 0, folder: 0, relPath: 'a', size: 1),
        MoveFile(n: 1, folder: 1, relPath: 'b', size: 1),
      ],
    );
    expect(MoveCopy.plan(m, musicRoot: music, podcastsDir: pod).values, [
      p.join(music, 'Music'),
      p.join(music, 'music (2)'),
    ]);
  });

  test(
    '10 GB to copy with 8 GB free: both numbers, nothing copied (R-371)',
    () async {
      const gb = 1024 * 1024 * 1024;
      final m = manifest(
        [
          (0, 'a.mp3', [1]),
        ],
        ['/old'],
        sizeOf: 10 * gb,
      );
      free = 8 * gb;
      var opened = 0;
      final r = await copy(onOpen: (_) => opened++).run(m);
      expect(r.insufficientSpace, isTrue);
      expect(r.needed, 10 * gb + 500 * 1024 * 1024);
      expect(r.free, 8 * gb);
      expect(opened, 0);
      expect(Directory(music).existsSync(), isFalse);
    },
  );

  test(
    'corrupted in transit: skipped, nothing left, next one copied',
    () async {
      final m = manifest(
        [
          (0, 'a.mp3', [1, 2, 3, 4]),
          (0, 'b.mp3', [5, 6, 7, 8]),
        ],
        ['/old'],
      );
      lie = {0};
      final r = await copy().run(m);
      expect(r.files[0].skip, MoveSkip.hashMismatch);
      expect(r.files[1].skip, isNull);
      expect(Directory(music).listSync().map((e) => p.basename(e.path)), [
        'b.mp3',
      ]);
    },
  );

  test('space running out mid-copy stops with the reason', () async {
    final m = manifest(
      [
        (0, 'a.mp3', [1, 2, 3, 4]),
        (0, 'b.mp3', [5, 6, 7, 8]),
      ],
      ['/old'],
    );
    free = 1 << 40;
    final c = MoveCopy(
      sha: (n) async => sha256.convert(data[n]!).toString(),
      openFile: (n) {
        free = 100; // the disk fills up while the first file arrives
        return Stream.value(data[n]!);
      },
      musicRoot: music,
      podcastsDir: pod,
      freeSpace: (_) async => free,
    );
    final r = await c.run(m);
    expect(r.files[0].skip, isNull);
    expect(r.files[1].skip, MoveSkip.noSpace);
    expect(File(p.join(music, 'b.mp3')).existsSync(), isFalse);
  });

  test('cancel stops the copy and leaves nothing', () async {
    final m = manifest(
      [
        (0, 'a.mp3', [1, 2]),
        (0, 'b.mp3', [3, 4]),
      ],
      ['/old'],
    );
    final cancel = MoveCancel();
    final r = await copy().run(
      m,
      cancel: cancel,
      onProgress: (_, _, f) => cancel.cancelled = true,
    );
    expect(r.cancelled, isTrue);
    expect(r.files.every((f) => f.skip == MoveSkip.cancelled), isTrue);
    expect(Directory(music).listSync(), isEmpty);
  });

  test(
    'a name the file system refuses is sanitized, with the reason',
    () async {
      final m = manifest(
        [
          (0, 'a${'x' * 300}.mp3', [1, 2]),
        ],
        ['/old'],
      );
      final r = await copy().run(m);
      expect(r.files.single.skip, isNull);
      expect(r.files.single.note, contains('renamed'));
    },
  );

  test('unreadable on the old side: skipped', () async {
    final m = manifest(
      [
        (0, 'a.mp3', [1, 2]),
      ],
      ['/old'],
    );
    final r = await MoveCopy(
      sha: (_) async => '',
      openFile: (_) => Stream.error(Exception('gone')),
      musicRoot: music,
      podcastsDir: pod,
      freeSpace: (_) async => null,
    ).run(m);
    expect(r.files.single.skip, MoveSkip.unreadable);
  });

  for (final c in [
    (MoveFailure.refused, MoveFailure.stopped),
    (MoveFailure.unreachable, MoveFailure.unreachable),
  ]) {
    test(
      'old answers ${c.$1.name} mid-copy: the run stops as ${c.$2.name}, the rest stays pending in the journal',
      () async {
        final m = manifest(
          [
            (0, 'a.mp3', [1, 2]),
            (0, 'b.mp3', [3, 4]),
            (0, 'c.mp3', [5, 6]),
          ],
          ['/old'],
        );
        final jf = File(p.join(tmp.path, 'j', 'journal.json'));
        final j = MoveJournal(jf);
        final run = MoveCopy(
          sha: (n) async => sha256.convert(data[n]!).toString(),
          openFile: (n) => n == 1
              ? Stream.error(MoveException(c.$1))
              : Stream.value(data[n]!),
          musicRoot: music,
          podcastsDir: pod,
          freeSpace: (_) async => null,
        ).run(m, journal: j);
        await expectLater(
          run,
          throwsA(
            isA<MoveException>().having((e) => e.failure, 'failure', c.$2),
          ),
        );
        final back = await MoveJournal.load(jf);
        expect(back.entries.length, 1); // only a.mp3
        expect(back.entries.values.single.done, isTrue);
        expect(back.phase, 'copying');
      },
    );
  }

  test('stale <n>.part files in the work folder are removed at the start', () async {
    final work = Directory(p.join(tmp.path, 'work'))..createSync();
    final stale = File(p.join(work.path, '7.part'))..writeAsBytesSync([1]);
    final other = File(p.join(work.path, 'song.part'))..writeAsBytesSync([1]);
    final m = manifest([(0, 'a.mp3', [1, 2])], ['/old']);
    await MoveCopy(
      sha: (n) async => sha256.convert(data[n]!).toString(),
      openFile: (n) => Stream.value(data[n]!),
      musicRoot: music,
      podcastsDir: pod,
      freeSpace: (_) async => null,
      workDir: work.path,
    ).run(m);
    expect(stale.existsSync(), isFalse);
    expect(other.existsSync(), isTrue);
  });

  List<String> parts() => [
    for (final e in tmp.listSync(recursive: true))
      if (e.path.endsWith('.part')) e.path,
  ];

  test('a relPath with .., absolute, empty, or a folder named .. never leaves the roots', () async {
    final rels = ['../escape.mp3', 'a/../../x.mp3', '/abs/x.mp3', 'C:/x.mp3', ''];
    final m = MoveManifest(
      schemaVersion: 1,
      appVersion: '1',
      flavor: 'x',
      folders: ['/old/..', '/old/Other'],
      files: [
        for (var i = 0; i < rels.length; i++) MoveFile(n: i, folder: 1, relPath: rels[i], size: 1),
        MoveFile(n: rels.length, folder: 0, relPath: 'a.mp3', size: 1),
      ],
    );
    for (var i = 0; i <= rels.length; i++) {
      data[i] = [1];
    }
    final r = await copy().run(m);
    expect(r.files.where((f) => f.skip == null).length, 1, reason: 'only the file of the ".." folder, renamed');
    expect(r.files.take(rels.length).every((f) => f.skip == MoveSkip.writeFailed && f.note == 'unsafe path'), isTrue);
    for (final e in tmp.listSync(recursive: true).whereType<File>()) {
      expect(p.isWithin(music, e.path) || p.isWithin(pod, e.path), isTrue, reason: e.path);
    }
    expect(File(p.join(tmp.path, 'escape.mp3')).existsSync(), isFalse);
    expect(r.copied.single.dest, startsWith(p.join(music, 'track')));
  });

  test('plan: folder names that are drives, reserved or ".." become safe names', () {
    final m = MoveManifest(
      schemaVersion: 1,
      appVersion: '1',
      flavor: 'x',
      folders: [r'C:\', '/x/..', '/x/CON', '/x/a:b'],
      files: [for (var i = 0; i < 4; i++) MoveFile(n: i, folder: i, relPath: 'a', size: 1)],
    );
    for (final v in MoveCopy.plan(m, musicRoot: music, podcastsDir: pod).values) {
      expect(p.dirname(v), music);
      expect(p.basename(v), isNot(anyOf('..', contains(':'))));
    }
  });

  test('an existing file is never overwritten: the copy takes " (2)" and says so', () async {
    final m = manifest([(0, 'a.mp3', [1, 2, 3])], ['/old']);
    Directory(music).createSync(recursive: true);
    File(p.join(music, 'a.mp3')).writeAsBytesSync([9]);
    File(p.join(music, 'a (2).mp3')).writeAsBytesSync([8]);
    final r = await copy().run(m);
    expect(File(p.join(music, 'a.mp3')).readAsBytesSync(), [9]);
    expect(File(p.join(music, 'a (2).mp3')).readAsBytesSync(), [8]);
    expect(r.files.single.dest, p.join(music, 'a (3).mp3'));
    expect(r.files.single.note, contains('renamedExists'));
    expect(parts(), isEmpty);
  });

  test('a lost journal: files already there with the same size and hash are not copied again, a different one is', () async {
    final m = manifest([
      (0, 'a.mp3', [1, 2, 3]),
      (0, 'b.mp3', [4, 5, 6]),
    ], ['/old']);
    Directory(music).createSync(recursive: true);
    File(p.join(music, 'a.mp3')).writeAsBytesSync([1, 2, 3]);
    File(p.join(music, 'b.mp3')).writeAsBytesSync([7, 7, 7]); // same size, other content
    final opened = <int>[];
    final r = await copy(onOpen: opened.add).run(m);
    expect(r.files[0].dest, p.join(music, 'a.mp3'));
    expect(r.files[0].note, kNoteAlreadyThere);
    expect(opened, [1], reason: 'nothing travelled for the identical file');
    expect(File(p.join(music, 'a (2).mp3')).existsSync(), isFalse);
    expect(File(p.join(music, 'b.mp3')).readAsBytesSync(), [7, 7, 7]);
    expect(r.files[1].dest, p.join(music, 'b (2).mp3'));
    expect(r.files[1].note, contains('renamedExists'));
  });

  group('a lost journal: the old device cannot give the sha of a file already there', () {
    MoveCopy withSha(Future<String> Function(int n) sha) => MoveCopy(
      sha: sha,
      openFile: (n) => Stream.value(data[n]!),
      musicRoot: music,
      podcastsDir: pod,
      freeSpace: (_) async => null,
    );
    MoveManifest two() {
      final m = manifest([
        (0, 'a.mp3', [1, 2, 3]),
        (0, 'b.mp3', [4, 5, 6]),
      ], ['/old']);
      Directory(music).createSync(recursive: true);
      File(p.join(music, 'a.mp3')).writeAsBytesSync([1, 2, 3]);
      return m;
    }

    test('failed: only that file is skipped as unreadable, the move goes on', () async {
      final r = await withSha((n) async {
        if (n == 0) throw const MoveException(MoveFailure.failed);
        return sha256.convert(data[n]!).toString();
      }).run(two());
      expect(r.files[0].skip, MoveSkip.unreadable);
      expect(File(p.join(music, 'a.mp3')).readAsBytesSync(), [1, 2, 3]);
      expect(r.files[1].dest, p.join(music, 'b.mp3'));
    });

    for (final c in [
      (MoveFailure.refused, MoveFailure.stopped),
      (MoveFailure.unreachable, MoveFailure.unreachable),
    ]) {
      test('${c.$1.name} ends the move as ${c.$2.name}', () async {
        await expectLater(
          withSha((n) async => throw MoveException(c.$1)).run(two()),
          throwsA(isA<MoveException>().having((e) => e.failure, 'failure', c.$2)),
        );
      });
    }

    test('an upper-case sha still matches, and the adopted file keeps its sha for the journal', () async {
      final m = two();
      final r = await withSha((n) async => sha256.convert(data[n]!).toString().toUpperCase()).run(m);
      expect(r.files[0].note, kNoteAlreadyThere);
      expect(r.files[0].sha, sha256.convert([1, 2, 3]).toString());
    });

    test('a link at the destination is never adopted, even with the same content', () async {
      final m = two();
      final outside = File(p.join(tmp.path, 'outside.mp3'))..writeAsBytesSync([1, 2, 3]);
      File(p.join(music, 'a.mp3')).deleteSync();
      Link(p.join(music, 'a.mp3')).createSync(outside.path);
      final r = await withSha((n) async => sha256.convert(data[n]!).toString()).run(m);
      expect(r.files[0].note, isNot(kNoteAlreadyThere));
      expect(r.files[0].dest, isNot(p.join(music, 'a.mp3')));
      expect(outside.readAsBytesSync(), [1, 2, 3]);
    }, skip: Platform.isWindows ? 'symlinks need privileges on Windows' : false);
  });

  test('collision where the free name is a directory and a failed rename leave no .part', () async {
    final m = manifest([(0, 'a.mp3', [1, 2])], ['/old']);
    Directory(p.join(music, 'a.mp3')).createSync(recursive: true);
    final r = await copy().run(m);
    expect(r.files.single.dest, p.join(music, 'a (2).mp3'));
    expect(parts(), isEmpty);
    // The hash fails after a name was claimed: nothing stays behind.
    lie = {0};
    File(p.join(music, 'a (2).mp3')).deleteSync();
    expect((await copy().run(m)).files.single.skip, MoveSkip.hashMismatch);
    expect(parts(), isEmpty);
    expect(File(p.join(music, 'a (2).mp3')).existsSync(), isFalse);
  });

  test('a refused name: sanitized with a note; a second failure is writeFailed with no .part', () async {
    final m = manifest([(0, 'x' * 300, [1])], ['/old']);
    expect((await copy().run(m)).files.single.note, contains('renamed'));
    // Dest parent is a file: every attempt fails.
    Directory(music).createSync(recursive: true);
    File(p.join(music, 'blocked')).writeAsStringSync('f');
    final m2 = manifest([(0, 'blocked/a.mp3', [1])], ['/old']);
    final r = await copy().run(m2);
    expect(r.files.single.skip, MoveSkip.writeFailed);
    expect(parts(), isEmpty);
  });

  test('a 252-byte name keeps its extension: the temp name is short', () async {
    final name = '${'x' * 248}.mp3';
    final m = manifest([(0, name, [1, 2])], ['/old']);
    final r = await copy().run(m);
    expect(r.files.single.skip, isNull);
    expect(p.basename(r.files.single.dest!), name);
    expect(r.files.single.note, isNull);
  });

  test('space: exactly total+margin passes, one byte less does not; podcasts check their own dir', () async {
    final m = manifest([(0, 'a.mp3', [1, 2, 3, 4])], ['/old']);
    MoveCopy withFree(Future<int?> Function(String) fn) => MoveCopy(
      sha: (n) async => sha256.convert(data[n]!).toString(),
      openFile: (n) => Stream.value(data[n]!),
      musicRoot: music,
      podcastsDir: pod,
      freeSpace: fn,
      margin: 10,
    );
    expect((await withFree((_) async => 14).run(m)).insufficientSpace, isFalse);
    final r = await withFree((_) async => 13).run(manifest([(0, 'b.mp3', [1, 2, 3, 4])], ['/old']));
    expect((r.insufficientSpace, r.needed, r.free), (true, 14, 13));
    // Music has room, the podcasts dir has not: only the episode stops.
    final pm = MoveManifest(
      schemaVersion: 1,
      appVersion: '1',
      flavor: 'x',
      folders: ['/m', '/p'],
      files: const [
        MoveFile(n: 0, folder: 0, relPath: 'a.mp3', size: 1),
        MoveFile(n: 1, folder: 1, relPath: 'e.mp3', size: 1, podcast: true),
      ],
    );
    data[0] = [1];
    data[1] = [2];
    final r2 = await withFree((d) async => d == pod ? 5 : 1000).run(pm);
    expect(r2.files[0].skip, isNull);
    expect(r2.files[1].skip, MoveSkip.noSpace);
  });

  test('progress is throttled to about 10 per second but ends at the total', () async {
    final m = manifest([(0, 'a.mp3', List.filled(2000, 1))], ['/old']);
    final ticks = <int>[];
    await MoveCopy(
      sha: (n) async => sha256.convert(data[n]!).toString(),
      openFile: (n) => Stream.fromIterable([for (var i = 0; i < 2000; i++) [1]]),
      musicRoot: music,
      podcastsDir: pod,
      freeSpace: (_) async => null,
    ).run(m, onProgress: (d, t, f) => ticks.add(d));
    expect(ticks.length, lessThan(50));
    expect(ticks.last, 2000);
  });
}

