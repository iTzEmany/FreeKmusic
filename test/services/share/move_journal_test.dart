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

  test(
    'folders whose names hold the separator do not share a journal key',
    () async {
      data
        ..clear()
        ..['c'] = List.filled(10, 1)
        ..['b|c'] = List.filled(20, 2);
      final m = MoveManifest(
        schemaVersion: 1,
        appVersion: '1',
        flavor: 'full',
        folders: ['/old/a|b', '/old/a'],
        files: const [
          MoveFile(n: 0, folder: 0, relPath: 'c', size: 10),
          MoveFile(n: 1, folder: 1, relPath: 'b|c', size: 20),
        ],
      );
      final r = await copy(m).run(m, journal: await MoveJournal.load(jf));
      expect(r.copied.length, 2);
      for (final f in r.copied) {
        expect(File(f.dest!).existsSync(), isTrue, reason: f.dest);
      }
      expect((await MoveJournal.load(jf)).entries, hasLength(2));
    },
  );

  test('after the space ends, journal-done files still count as copied', () async {
    final m = manifest(['f0.mp3', 'f1.mp3', 'f2.mp3']);
    await copy(m).run(m, journal: await MoveJournal.load(jf));
    // The journal knows f1 and f2 only; f0 is gone and there is no room for it.
    final j = await MoveJournal.load(jf);
    File(p.join(music, 'f0.mp3')).deleteSync();
    j.entries.remove(MoveJournal.keyOf(m, m.files[0]));
    var asked = 0;
    final c = copy(m, space: (_) async => ++asked == 1 ? 1 << 30 : 10);
    final r = await c.run(m, journal: j);
    expect(r.copied.map((f) => f.n), [1, 2]);
    expect(r.files.firstWhere((f) => f.n == 0).skip, MoveSkip.noSpace);
    expect(c.verifiedBytes, 101 + 102);
  });

  test('a different same-size file at the old dest is never deleted: the copy gets another name', () async {
    var m = manifest(['f0.mp3']);
    await copy(m).run(m, journal: await MoveJournal.load(jf));
    final dest = File(p.join(music, 'f0.mp3'))
      ..writeAsBytesSync(List.filled(100, 5));
    m = manifest(['f0.mp3']);
    final r = await copy(m).run(m, journal: await MoveJournal.load(jf));
    expect(
      dest.readAsBytesSync(),
      List.filled(100, 5),
      reason: 'the other file stays',
    );
    expect(r.copied.single.dest, p.join(music, 'f0 (2).mp3'));
    expect(r.copied.single.note, kNoteRenamedExists);
  });

  test(
    'the old device unreachable at the resume: the good copies are kept',
    () async {
      final m = manifest(['f0.mp3', 'f1.mp3']);
      await copy(m).run(m, journal: await MoveJournal.load(jf));
      final down = MoveCopy(
        sha: (_) => Future.error(const SocketException('down')),
        openFile: (_) => Stream.error(const SocketException('down')),
        musicRoot: music,
        podcastsDir: pod,
        freeSpace: (_) async => null,
        margin: 0,
      );
      final j = await MoveJournal.load(jf);
      final r = await down.run(m, journal: j);
      expect(r.copied, isEmpty);
      expectAllEqual({'f0.mp3', 'f1.mp3'});
      expect(File(p.join(music, 'f0 (2).mp3')).existsSync(), isFalse);
      expect(
        (await MoveJournal.load(jf)).entries.values.every((e) => e.done),
        isTrue,
        reason: 'the record of the copies survives the failed retry',
      );
    },
  );

  test('a journal dest outside the music and podcasts folders is ignored, never deleted', () async {
    final m = manifest(['f0.mp3']);
    final outside = File(p.join(tmp.path, 'precious.mp3'))
      ..writeAsBytesSync(data['f0.mp3']!);
    final j = MoveJournal(jf)
      ..entries[MoveJournal.keyOf(m, m.files[0])] = MoveJournalEntry(
        done: true,
        size: 100,
        sha256: sha256.convert(data['f0.mp3']!).toString(),
        dest: outside.path,
      );
    final r = await copy(m).run(m, journal: j);
    expect(outside.existsSync(), isTrue);
    expect(r.copied.single.dest, p.join(music, 'f0.mp3'));
  });

  test('the rename note survives a resume (R135)', () async {
    final m = manifest(['f0.mp3']);
    Directory(music).createSync(recursive: true);
    File(p.join(music, 'f0.mp3')).writeAsBytesSync([1]);
    final r1 = await copy(m).run(m, journal: await MoveJournal.load(jf));
    expect(r1.copied.single.note, kNoteRenamedExists);
    final r2 = await copy(m).run(m, journal: await MoveJournal.load(jf));
    expect(r2.copied.single.dest, r1.copied.single.dest);
    expect(r2.copied.single.note, kNoteRenamedExists);
  });

  test('deleteJournalCopies removes only done copies under the roots with the recorded size', () async {
    final m = manifest(['f0.mp3', 'f1.mp3']);
    await copy(m).run(m, journal: await MoveJournal.load(jf));
    final outside = File(p.join(tmp.path, 'keep.mp3'))
      ..writeAsBytesSync([1, 2]);
    final j = await MoveJournal.load(jf);
    j.entries['x'] = MoveJournalEntry(done: true, size: 2, dest: outside.path);
    await deleteJournalCopies(j, [music]);
    expect(File(p.join(music, 'f0.mp3')).existsSync(), isFalse);
    expect(File(p.join(music, 'f1.mp3')).existsSync(), isFalse);
    expect(outside.existsSync(), isTrue);
  });

  test('deleteJournalCopies removes the folders it emptied, never the root or a folder with other files', () async {
    final sub = Directory(p.join(music, 'A', 'B'))..createSync(recursive: true);
    final mine = File(p.join(sub.path, 'x.mp3'))..writeAsBytesSync([1, 2]);
    final busy = Directory(p.join(music, 'C'))..createSync();
    final mine2 = File(p.join(busy.path, 'y.mp3'))..writeAsBytesSync([1, 2]);
    File(p.join(busy.path, 'other.mp3')).writeAsBytesSync([9]);
    final j = MoveJournal(jf);
    j.entries['x'] = MoveJournalEntry(done: true, size: 2, dest: mine.path);
    j.entries['y'] = MoveJournalEntry(done: true, size: 2, dest: mine2.path);
    await deleteJournalCopies(j, [music]);
    expect(Directory(p.join(music, 'A')).existsSync(), isFalse);
    expect(busy.existsSync(), isTrue);
    expect(Directory(music).existsSync(), isTrue);
  });
}
