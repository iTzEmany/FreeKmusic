import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/tags/safe_tag_writer.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:codecore/services/tags/tag_reader.dart';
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
  }) => SafeTagWriter(
    writer: _Writer(),
    reader: _Reader(),
    workDir: work,
    backups: TagBackupStore(bak),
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
}

String sha256Hex(String path) => sha256.convert(File(path).readAsBytesSync()).toString();
