import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/online/media_publisher.dart';
import 'package:codecore/services/tags/safe_tag_writer.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:codecore/services/tags/tag_reader.dart';
import 'package:codecore/services/tags/tag_work_journal.dart';
import 'package:codecore/services/tags/tag_writer.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Fake "audio file": line 1 is the audio, `title=` the tag.
class _Reader implements TagReader {
  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async {
    final l = File(path).readAsLinesSync();
    return TagInfo(title: l.length > 1 ? l[1].substring(6) : null, durationMs: 1000);
  }
}

class _Writer implements TagWriter {
  @override
  bool supports(String format) => format == 'mp3';

  @override
  Future<void> write(String path, TagChanges c) async {
    File(path).writeAsStringSync('${File(path).readAsLinesSync().first}\ntitle=${c.title}');
  }
}

void main() {
  late Directory root, work, bak;
  late String song, before;
  const original = 'AUDIO-AUDIO-AUDIO-AUDIO\ntitle=Old';

  setUp(() {
    root = Directory.systemTemp.createTempSync('tagj');
    work = Directory(p.join(root.path, 'tagwork'));
    bak = Directory(p.join(root.path, 'bk'));
    song = p.join(root.path, 'a.mp3');
    File(song).writeAsStringSync(original);
    before = sha256Hex(song);
  });
  tearDown(() => root.deleteSync(recursive: true));

  SafeTagWriter make(
    Future<void> Function(String, String) install, {
    Future<int?> Function(String)? free,
    TagBackupStore? store,
  }) => SafeTagWriter(
    writer: _Writer(),
    reader: _Reader(),
    workDir: work,
    backups: store ?? TagBackupStore(bak, workDir: work),
    install: install,
    freeSpace: free ?? (_) async => null,
  );

  Future<void> ok(String from, String to) async {
    await File(from).copy(to);
    await File(from).delete();
  }

  Future<void> truncateThenFail(String from, String to) async {
    File(to).writeAsBytesSync(utf8.encode('AUD')); // half written
    throw const FileSystemException('disk gone');
  }

  List<String> workFiles() => work.existsSync() ? [for (final f in work.listSync()) p.basename(f.path)] : [];

  Future<void> expectRefused(Future<Object?> f) =>
      expectLater(f, throwsA(isA<TagWriteException>()));

  test('success: new tags, no journal, no copy left in tagwork', () async {
    await make(ok).write(song, const TagChanges(title: 'New'), backup: false);
    expect(File(song).readAsStringSync(), endsWith('title=New'));
    expect(workFiles(), isEmpty);
  });

  test('not enough free space: refused before anything is touched', () async {
    await expectRefused(make(ok, free: (_) async => 1000).write(song, const TagChanges(title: 'New')));
    expect(sha256Hex(song), before);
    expect(workFiles(), isEmpty);
    expect(await TagBackupStore(bak).list(), isEmpty);
  });

  test('install fails before writing anything: file identical, journal gone', () async {
    await expectRefused(
      make((_, _) async => throw const FileSystemException('refused')).write(song, const TagChanges(title: 'New'), backup: false),
    );
    expect(sha256Hex(song), before);
    expect(workFiles(), isEmpty);
  });

  test('install truncates the file mid-copy and throws: the original is put back', () async {
    var calls = 0;
    Future<void> inst(String a, String b) => ++calls == 1 ? truncateThenFail(a, b) : ok(a, b);
    await expectRefused(make(inst).write(song, const TagChanges(title: 'New'), backup: false));
    expect(calls, 2, reason: 'the restore used the same install');
    expect(sha256Hex(song), before);
    expect(workFiles(), isEmpty);
  });

  test('install reports success but the file is wrong: verify catches it, original back', () async {
    var calls = 0;
    Future<void> inst(String a, String b) async {
      if (++calls == 1) {
        File(b).writeAsStringSync('WRONG');
        await File(a).delete();
      } else {
        await ok(a, b);
      }
    }

    await expectRefused(make(inst).write(song, const TagChanges(title: 'New')));
    expect(sha256Hex(song), before);
    expect(workFiles(), isEmpty);
  });

  test('install throws after replacing the file (backup kept): original back and a backup exists', () async {
    var calls = 0;
    Future<void> inst(String a, String b) async {
      await ok(a, b);
      if (++calls == 1) throw const FileSystemException('late error');
    }

    await expectRefused(make(inst).write(song, const TagChanges(title: 'New')));
    expect(sha256Hex(song), before);
    expect(await TagBackupStore(bak).list(), hasLength(1));
  });

  test('the restore fails too: journal and copy stay, recover() puts the original back', () async {
    final w = make(truncateThenFail);
    await expectRefused(w.write(song, const TagChanges(title: 'New'), backup: false));
    expect(File(song).lengthSync(), 3);
    expect(workFiles().where((f) => f.endsWith('.json')), hasLength(1));
    expect(workFiles().where((f) => f.endsWith('.orig')), hasLength(1));

    await make(ok).recoverInterrupted();
    expect(sha256Hex(song), before);
    expect(workFiles(), isEmpty);
  });

  test('download (backup: false) keeps a .orig and a journal during the write', () async {
    var seen = <String>[];
    Future<void> inst(String a, String b) async {
      seen = workFiles();
      await ok(a, b);
    }

    await make(inst).write(song, const TagChanges(title: 'New'), backup: false);
    expect(seen.where((f) => f.endsWith('.orig')), hasLength(1));
    expect(seen.where((f) => f.endsWith('.json')), hasLength(1));
    expect(await TagBackupStore(bak).list(), isEmpty);
  });

  group('recover()', () {
    Future<void> interrupted(String destContent) async {
      // A crash during the install: journal + .orig written, dest in whatever state.
      final w = make(truncateThenFail);
      await expectRefused(w.write(song, const TagChanges(title: 'New'), backup: false));
      File(song).writeAsStringSync(destContent);
    }

    test('destination is the new file: journal and copy cleaned, file untouched', () async {
      await interrupted('x');
      final e = work.listSync().whereType<File>().firstWhere((f) => f.path.endsWith('.json'));
      final m = jsonDecode(e.readAsStringSync()) as Map<String, dynamic>;
      final newFile = '${File(song).readAsLinesSync().first}\ntitle=New';
      // Make the destination equal the journal's `new` hash: rebuild the same bytes the writer made.
      File(song).writeAsStringSync(original.replaceFirst('title=Old', 'title=New'));
      expect(sha256Hex(song), m['newSha'], reason: newFile);
      await make(ok).recoverInterrupted();
      expect(File(song).readAsStringSync(), endsWith('title=New'));
      expect(workFiles(), isEmpty);
    });

    test('destination is the original: cleaned', () async {
      await interrupted(original);
      await make((_, _) async => fail('no install needed')).recoverInterrupted();
      expect(sha256Hex(song), before);
      expect(workFiles(), isEmpty);
    });

    test('destination truncated: original reinstalled and verified', () async {
      await interrupted('AU');
      await make(ok).recoverInterrupted();
      expect(sha256Hex(song), before);
      expect(workFiles(), isEmpty);
    });

    test('orphans go (tagwork without journal, .bak without .json); what a journal references stays', () async {
      await interrupted('AU');
      work.createSync(recursive: true);
      File(p.join(work.path, 'stray.mp3')).writeAsStringSync('x');
      bak.createSync(recursive: true);
      File(p.join(bak.path, 'lonely.bak')).writeAsStringSync('x');
      final keptBak = TagBackupStore(bak);
      await File(song).copy(p.join(root.path, 'b.mp3'));
      final real = await keptBak.add(song);
      // A journal that cannot be restored (original gone for good is not the case: use a failing install).
      await make((_, _) async => throw const FileSystemException('still failing')).recoverInterrupted();
      expect(File(song).lengthSync(), 2, reason: 'not restored yet');
      expect(workFiles().where((f) => f.endsWith('.orig')), hasLength(1), reason: 'kept for the retry');
      expect(File(p.join(work.path, 'stray.mp3')).existsSync(), isFalse);
      expect(File(p.join(bak.path, 'lonely.bak')).existsSync(), isFalse);
      expect(keptBak.dataFile(real).existsSync(), isTrue);
    });
  });

  group('journal pins, queue and edge cases (192 review fixes)', () {
    TagBackupStore store() => TagBackupStore(bak, workDir: work);
    Future<void> alwaysTruncate(String a, String b) => truncateThenFail(a, b);

    test('clearAll during a live write does not remove the original the journal needs', () async {
      final s = store();
      var calls = 0;
      Future<void> inst(String a, String b) async {
        if (++calls == 1) {
          await s.clearAll();
          await truncateThenFail(a, b);
        }
        await ok(a, b);
      }

      await expectRefused(make(inst, store: s).write(song, const TagChanges(title: 'New')));
      expect(sha256Hex(song), before);
      expect(workFiles(), isEmpty);
    });

    test('a kept journal pins its .bak: clearAll and prune leave it, recover() restores from it', () async {
      final s = TagBackupStore(bak, maxCount: 1, workDir: work);
      await expectRefused(make(alwaysTruncate, store: s).write(song, const TagChanges(title: 'New')));
      expect(File(song).lengthSync(), 3);
      await s.clearAll();
      expect(bak.listSync().whereType<File>().where((f) => f.path.endsWith('.bak')), hasLength(1));
      final other = File(p.join(root.path, 'o.mp3'))..writeAsStringSync('o');
      await s.add(other.path);
      await s.add(other.path);
      expect(bak.listSync().where((f) => f.path.endsWith('.bak')), hasLength(2), reason: 'pinned + the newest');
      await make(ok, store: s).recoverInterrupted();
      expect(sha256Hex(song), before);
      expect(workFiles(), isEmpty);
    });

    test('clearAll removes leftovers and unreadable entries, not what a journal needs', () async {
      bak.createSync(recursive: true);
      for (final n in ['z.bak', 'z.json', 'y.json.tmp', 'x.restore', 'w.1234.restore']) {
        File(p.join(bak.path, n)).writeAsStringSync(n == 'z.json' ? '{"path":1}' : 'x');
      }
      await store().clearAll();
      expect(bak.listSync(), isEmpty);
    });

    test('an unreadable journal pins every backup', () async {
      bak.createSync(recursive: true);
      work.createSync(recursive: true);
      File(p.join(work.path, 'bad.json')).writeAsStringSync('not json');
      File(p.join(bak.path, 'a.bak')).writeAsStringSync('x');
      File(p.join(bak.path, 'a.json')).writeAsStringSync('{"path":"/x","createdAt":1,"size":1}');
      File(p.join(bak.path, 'junk.restore')).writeAsStringSync('x');
      await store().clearAll();
      expect(bak.listSync().map((f) => p.basename(f.path)), unorderedEquals(['a.bak', 'a.json']));
    });

    test('prune keeps the newest backup even when it alone exceeds maxBytes', () async {
      final s = TagBackupStore(bak, maxBytes: 10);
      final big = File(p.join(root.path, 'big.mp3'))..writeAsBytesSync(List.filled(11, 1));
      await s.add(big.path);
      expect(await s.list(), hasLength(1));
    });

    test('maxBytes boundary: a total equal to maxBytes is kept, one over drops the oldest', () async {
      final s = TagBackupStore(bak, maxBytes: 10);
      final f = File(p.join(root.path, 'five.mp3'))..writeAsBytesSync(List.filled(5, 1));
      await s.add(f.path);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await s.add(f.path);
      expect(await s.list(), hasLength(2));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await s.add(f.path);
      expect(await s.list(), hasLength(2));
    });

    test('recoverInterrupted waits for a running write, also from a second instance', () async {
      final gate = Completer<void>();
      var installing = false;
      Future<void> inst(String a, String b) async {
        installing = true;
        await gate.future;
        await ok(a, b);
      }

      final w = make(inst).write(song, const TagChanges(title: 'New'));
      while (!installing) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      var recovered = false;
      final r = make(ok).recoverInterrupted().then((_) => recovered = true);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(recovered, isFalse);
      gate.complete();
      await w; // the live write is not killed by the recovery
      await r;
      expect(File(song).readAsStringSync(), endsWith('title=New'));
      expect(workFiles(), isEmpty);
    });

    test('compare-and-swap: a file changed after the backup copy is not overwritten', () async {
      final s = _ChangingStore(bak, work, song);
      var installed = false;
      await expectLater(
        make((a, b) async => installed = true, store: s).write(song, const TagChanges(title: 'New')),
        throwsA(isA<TagWriteException>().having((e) => e.reason, 'reason', TagWriteReason.verifyFailed)),
      );
      expect(installed, isFalse);
      expect(File(song).readAsStringSync(), endsWith('EXTERNAL'));
      expect(workFiles(), isEmpty);
    });

    test('a rollback frees the tagged copy first (it needs the room)', () async {
      var calls = 0;
      var tmpLeft = <String>[];
      Future<void> inst(String a, String b) async {
        if (++calls == 1) await truncateThenFail(a, b);
        tmpLeft = workFiles().where((f) => f.endsWith('.mp3') && !f.contains('.restore')).toList();
        await ok(a, b);
      }

      await expectRefused(make(inst).write(song, const TagChanges(title: 'New')));
      expect(tmpLeft, isEmpty);
      expect(sha256Hex(song), before);
    });

    test('a restore that writes wrong bytes is detected: journal kept, the write fails', () async {
      var calls = 0;
      Future<void> inst(String a, String b) async {
        if (++calls == 1) return truncateThenFail(a, b);
        File(b).writeAsStringSync('WRONG');
        await File(a).delete();
      }

      await expectRefused(make(inst).write(song, const TagChanges(title: 'New')));
      expect(workFiles().where((f) => f.endsWith('.json')), hasLength(1));
      expect(File(song).readAsStringSync(), 'WRONG');
    });

    test('a damaged destination error rolls back and surfaces as ioError', () async {
      var calls = 0;
      Future<void> inst(String a, String b) async {
        if (++calls > 1) return ok(a, b);
        File(b).writeAsBytesSync([1]);
        throw DamagedDestinationException('replace failed', b);
      }

      await expectLater(
        make(inst).write(song, const TagChanges(title: 'New')),
        throwsA(isA<TagWriteException>().having((e) => e.reason, 'reason', TagWriteReason.ioError)),
      );
      expect(sha256Hex(song), before);
    });

    test('a path with a kept journal is refused: its bytes are not an original', () async {
      final w = make(alwaysTruncate);
      await expectRefused(w.write(song, const TagChanges(title: 'New')));
      await expectLater(
        w.write(song, const TagChanges(title: 'Other')),
        throwsA(isA<TagWriteException>().having((e) => e.detail, 'detail', 'recovery pending')),
      );
      expect(File(song).lengthSync(), 3);
      await make(ok).recoverInterrupted();
      expect(sha256Hex(song), before);
    });

    test('two restores of the same backup at once both end with the backup bytes', () async {
      final s = store();
      final b = await s.add(song);
      File(song).writeAsStringSync('tagged');
      final w = make(ok, store: s);
      await Future.wait([w.restoreBackup(b), w.restoreBackup(b)]);
      expect(sha256Hex(song), before);
      expect(bak.listSync().where((f) => f.path.endsWith('.restore')), isEmpty);
    });

    test('recover: missing destination and missing folder keeps journal and original; found again, restored', () async {
      final sub = Directory(p.join(root.path, 'sd'))..createSync();
      final onSd = File(p.join(sub.path, 'a.mp3'))..writeAsStringSync(original);
      await expectRefused(make(alwaysTruncate).write(onSd.path, const TagChanges(title: 'New'), backup: false));
      sub.deleteSync(recursive: true); // drive gone
      await make(ok).recoverInterrupted();
      expect(workFiles().where((f) => f.endsWith('.json')), hasLength(1));
      expect(workFiles().where((f) => f.endsWith('.orig')), hasLength(1));
      sub.createSync();
      File(onSd.path).writeAsBytesSync([1, 2, 3]); // came back truncated
      await make(ok).recoverInterrupted();
      expect(sha256Hex(onSd.path), before);
      expect(workFiles(), isEmpty);
    });

    test('recover: destination deleted by the user (folder there): finished', () async {
      await expectRefused(make(alwaysTruncate).write(song, const TagChanges(title: 'New'), backup: false));
      File(song).deleteSync();
      await make(ok).recoverInterrupted();
      expect(File(song).existsSync(), isFalse);
      expect(workFiles(), isEmpty);
    });

    test('recover: a file the user changed long after the journal is kept, its original goes to the backups', () async {
      await expectRefused(make(alwaysTruncate).write(song, const TagChanges(title: 'New'), backup: false));
      File(song)
        ..writeAsStringSync('USER FILE')
        ..setLastModifiedSync(DateTime.now().add(kNewerUserFileMargin + const Duration(minutes: 5)));
      await make(ok).recoverInterrupted();
      expect(File(song).readAsStringSync(), 'USER FILE');
      expect(workFiles(), isEmpty);
      final list = await store().list();
      expect(list, hasLength(1));
      expect(sha256Hex(store().dataFile(list.single).path), before);
    });

    test('recover: an unreadable journal stays and only old orphans are swept', () async {
      work.createSync(recursive: true);
      File(p.join(work.path, 'bad.json')).writeAsStringSync('not json');
      final recent = File(p.join(work.path, 'recent.orig'))..writeAsStringSync('x');
      final old = File(p.join(work.path, 'old.orig'))
        ..writeAsStringSync('x')
        ..setLastModifiedSync(DateTime.now().subtract(kTagWorkOrphanAge + const Duration(days: 1)));
      await make(ok).recoverInterrupted();
      expect(File(p.join(work.path, 'bad.json')).existsSync(), isTrue);
      expect(recent.existsSync(), isTrue);
      expect(old.existsSync(), isFalse);
    });
  });
}

/// A store whose backup copy is followed by an outside edit of the file (a sync app, another tagger).
class _ChangingStore extends TagBackupStore {
  _ChangingStore(super.dir, Directory work, this.target) : super(workDir: work);
  final String target;

  @override
  Future<TagBackup> add(String originalPath, {String? from}) async {
    final b = await super.add(originalPath, from: from);
    File(target).writeAsStringSync('${File(target).readAsStringSync()}EXTERNAL');
    return b;
  }
}

String sha256Hex(String path) => sha256.convert(File(path).readAsBytesSync()).toString();
