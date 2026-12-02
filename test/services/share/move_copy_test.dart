import 'dart:io';

import 'package:codecore/services/share/move_copy.dart';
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
}
