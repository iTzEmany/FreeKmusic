import 'dart:io';

import 'package:codecore/services/share/move_copy.dart';
import 'package:codecore/services/share/move_journal.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Resume of a move: the journal skips what is already copied (R-376); the old device is only read (R-377).
void main() {
  late Directory tmp;
  late String music, pod;
  late File jf;
  final data = <String, List<int>>{}; // relPath -> bytes (the old device)
  var failFrom = 99; // opens of file n >= failFrom fail (the network drops)
  final opened = <String>[];

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('move-journal');
    music = p.join(tmp.path, 'Music');
    pod = p.join(tmp.path, 'pod');
    jf = MoveJournal.fileIn(p.join(tmp.path, 'support'));
    data.clear();
    opened.clear();
    failFrom = 99;
    for (var i = 0; i < 5; i++) {
      data['f$i.mp3'] = List.generate(100 + i, (k) => (k * (i + 3)) % 251);
    }
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  MoveManifest manifest([Iterable<String>? names]) {
    final rels = (names ?? data.keys).toList();
    return MoveManifest(
      schemaVersion: 1,
      appVersion: '1',
      flavor: 'full',
      folders: ['/old/Music'],
      files: [
        for (final (i, r) in rels.indexed)
          MoveFile(n: i, folder: 0, relPath: r, size: data[r]!.length),
      ],
    );
  }

  MoveCopy copy(MoveManifest m, {Future<int?> Function(String)? space}) =>
      MoveCopy(
        sha: (n) async => sha256.convert(data[m.files[n].relPath]!).toString(),
        openFile: (n) {
          if (n >= failFrom) return Stream.error(const SocketException('drop'));
          opened.add(m.files[n].relPath);
          final b = data[m.files[n].relPath]!;
          final h = b.length ~/ 2;
          return Stream.fromIterable([b.sublist(0, h), b.sublist(h)]);
        },
        musicRoot: music,
        podcastsDir: pod,
        freeSpace: space ?? (_) async => null,
        margin: 0,
      );

  void expectAllEqual([Set<String>? only]) {
    for (final e in data.entries.where((e) => only?.contains(e.key) ?? true)) {
      expect(
        sha256.convert(File(p.join(music, e.key)).readAsBytesSync()),
        sha256.convert(e.value),
        reason: e.key,
      );
    }
  }

  test('the network drops after 2 of 5: the resume copies only the other 3 (R-376)', () async {
    final m = manifest();
    failFrom = 2;
    final r1 = await copy(m).run(m, journal: await MoveJournal.load(jf));
    expect(r1.copied.length, 2);
    expect(jf.existsSync(), isTrue);
    expect(File('${jf.path}.tmp').existsSync(), isFalse);

    failFrom = 99;
    opened.clear();
    final r2 = await copy(m).run(m, journal: await MoveJournal.load(jf));
    expect(opened, ['f2.mp3', 'f3.mp3', 'f4.mp3']);
    expect(r2.copied.length, 5, reason: 'the 2 already there count as copied');
    expect(r2.copied.map((f) => f.dest), everyElement(isNotNull));
    expectAllEqual();
    expect((await MoveJournal.load(jf)).phase, 'copied');
  });

  test(
    'a half-written .part restarts from zero and leaves no leftover',
    () async {
      final m = manifest(['f0.mp3']);
      Directory(music).createSync(recursive: true);
      File(p.join(music, 'f0.mp3.part')).writeAsBytesSync([9, 9, 9]);
      final r = await copy(m).run(m, journal: await MoveJournal.load(jf));
      expect(r.copied.length, 1);
      expectAllEqual({'f0.mp3'});
      expect(File(p.join(music, 'f0.mp3.part')).existsSync(), isFalse);
    },
  );

  test(
    'the manifest changes: only the new and the changed files are copied',
    () async {
      var m = manifest();
      await copy(m).run(m, journal: await MoveJournal.load(jf));
      data['f1.mp3'] = [1, 2, 3, 4, 5, 6, 7, 8, 9]; // changed
      data['new.mp3'] = List.filled(60, 7); // added
      data.remove('f4.mp3'); // removed
      m = manifest();
      opened.clear();
      final r = await copy(m).run(m, journal: await MoveJournal.load(jf));
      expect(opened.toSet(), {'f1.mp3', 'new.mp3'});
      expect(r.copied.length, 5);
      expect(File(p.join(music, 'f1 (2).mp3')).existsSync(), isFalse);
      expectAllEqual();
    },
  );

  test('a same-size file with another hash is copied again', () async {
    var m = manifest(['f0.mp3']);
    await copy(m).run(m, journal: await MoveJournal.load(jf));
    data['f0.mp3'] = List.filled(100, 3);
    m = manifest(['f0.mp3']);
    final r = await copy(m).run(m, journal: await MoveJournal.load(jf));
    expect(r.copied.length, 1);
    expectAllEqual({'f0.mp3'});
  });

  test(
    'the space ends midway: clean stop, journal saved, the missing counted',
    () async {
      final m = manifest();
      var calls = 0;
      final r = await copy(
        m,
        space: (_) async => ++calls <= 3 ? 1 << 30 : 10,
      ).run(m, journal: await MoveJournal.load(jf));
      expect(r.copied.length, 2);
      expect(r.missing, 3);
      final j = await MoveJournal.load(jf);
      expect(j.entries.length, 2);
      expect(j.phase, 'copying');
      final r2 = await copy(m).run(m, journal: j);
      expect(r2.copied.length, 5);
      expectAllEqual();
    },
  );

  test(
    'cancel stops, keeps the journal and the files already copied',
    () async {
      final m = manifest();
      final cancel = MoveCancel();
      final r = await copy(m).run(
        m,
        journal: await MoveJournal.load(jf),
        cancel: cancel,
        onProgress: (d, t, f) {
          if (f.n == 1 && d >= 201) cancel.cancelled = true;
        },
      );
      expect(r.cancelled, isTrue);
      expect(r.missing, greaterThan(0));
      final j = await MoveJournal.load(jf);
      expect(j.entries.values.every((e) => e.done), isTrue);
      expect(j.entries.length, r.copied.length);
      final r2 = await copy(m).run(m, journal: j);
      expect(r2.copied.length, 5);
      expectAllEqual();
    },
  );

  test(
    'a corrupted journal is an empty one: files are checked, no error',
    () async {
      final m = manifest();
      await copy(m).run(m, journal: await MoveJournal.load(jf));
      jf.writeAsStringSync('{"entries": [oops');
      final j = await MoveJournal.load(jf);
      expect(j.entries, isEmpty);
      final r = await copy(m).run(m, journal: j);
      expect(r.copied.length, 5);
      expectAllEqual();
    },
  );

  test('a copied file deleted by hand is copied again', () async {
    final m = manifest();
    await copy(m).run(m, journal: await MoveJournal.load(jf));
    File(p.join(music, 'f2.mp3')).deleteSync();
    opened.clear();
    await copy(m).run(m, journal: await MoveJournal.load(jf));
    expect(opened, ['f2.mp3']);
    expectAllEqual();
  });

  test('the old device is read only: a copy and a resume leave its data identical (R-377)', () async {
    final before = {
      for (final e in data.entries) e.key: [...e.value],
    };
    final m = manifest();
    failFrom = 3;
    await copy(m).run(m, journal: await MoveJournal.load(jf));
    failFrom = 99;
    await copy(m).run(m, journal: await MoveJournal.load(jf));
    expect(data, before);
  });
}
