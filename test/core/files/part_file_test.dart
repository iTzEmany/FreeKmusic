import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/files/part_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('part_'));
  tearDown(() => dir.deleteSync(recursive: true));

  List<String> names() => dir.listSync().map((e) => p.basename(e.path)).toList()..sort();

  test('at: the part is <target>.part, commit renames it and abort removes it', () async {
    final pf = PartFile.at(p.join(dir.path, 'a.mp3'));
    expect(p.basename(pf.file.path), 'a.mp3.part');
    pf.file.writeAsStringSync('x');
    await pf.commit();
    expect(names(), ['a.mp3']);

    final again = PartFile.at(p.join(dir.path, 'b.mp3'))..file.writeAsStringSync('y');
    await again.abort();
    await again.abort(); // nothing left: no error
    expect(names(), ['a.mp3']);
  });

  test('concurrent reserve of one name gives distinct names and distinct parts, nothing on disk', () async {
    final all = await Future.wait([for (var i = 0; i < 50; i++) PartFile.reserve(dir.path, 'song', 'mp3')]);
    expect({for (final f in all) f.target}.length, 50);
    expect({for (final f in all) f.file.path}.length, 50);
    expect(all.map((f) => p.basename(f.target)), containsAll(['song.mp3', 'song (2).mp3', 'song (50).mp3']));
    expect(names(), isEmpty); // in-memory reservation: no placeholder in the folder
    for (final f in all) {
      await f.abort();
    }
  });

  test('reserve skips a name that is taken and keeps its content', () async {
    File(p.join(dir.path, 'song.mp3')).writeAsStringSync('mine');
    final pf = await PartFile.reserve(dir.path, 'song', 'mp3', jobId: 'j1');
    expect(p.basename(pf.target), 'song (2).mp3');
    expect(p.basename(pf.file.path), 'song (2).mp3.jobj1.part');
    expect(File(p.join(dir.path, 'song.mp3')).readAsStringSync(), 'mine');
    await pf.abort();
  });

  test('reserve skips a dangling symlink', () async {
    Link(p.join(dir.path, 'song.mp3')).createSync(p.join(dir.path, 'nowhere'));
    final pf = await PartFile.reserve(dir.path, 'song', 'mp3');
    expect(p.basename(pf.target), 'song (2).mp3');
    await pf.abort();
  }, skip: Platform.isWindows ? 'symlinks need privileges on Windows' : false);

  test('a released name is free again', () async {
    final a = await PartFile.reserve(dir.path, 'song', 'mp3');
    await a.abort();
    final b = await PartFile.reserve(dir.path, 'song', 'mp3');
    expect(p.basename(b.target), 'song.mp3');
    await b.abort();
  });

  test('commit puts the part at the name', () async {
    final pf = await PartFile.reserve(dir.path, 'song', 'mp3');
    pf.file.writeAsStringSync('bytes');
    final done = await pf.commit();
    expect(done.path, pf.target);
    expect(done.readAsStringSync(), 'bytes');
    expect(names(), ['song.mp3']);
  });

  test('commit does not overwrite a file that appeared meanwhile', () async {
    final pf = await PartFile.reserve(dir.path, 'song', 'mp3');
    pf.file.writeAsStringSync('bytes');
    File(pf.target).writeAsStringSync('theirs');
    await expectLater(pf.commit(), throwsA(isA<FileSystemException>()));
    await pf.abort();
    expect(File(pf.target).readAsStringSync(), 'theirs');
    expect(names(), ['song.mp3']);
  });

  test('abort after commit keeps the finished file', () async {
    final pf = await PartFile.reserve(dir.path, 'song', 'mp3');
    pf.file.writeAsStringSync('bytes');
    await pf.commit();
    await pf.abort();
    expect(names(), ['song.mp3']);
  });

  test('abort removes the part only, never a file at the name', () async {
    final pf = await PartFile.reserve(dir.path, 'song', 'mp3');
    pf.file.writeAsStringSync('half');
    File(pf.target).writeAsStringSync('theirs');
    await pf.abort();
    expect(names(), ['song.mp3']);
  });

  test('reserve of a 120-rune accented name gives a writable part', () async {
    final pf = await PartFile.reserve(dir.path, '\u00e9' * 120, 'mp3');
    pf.file.writeAsStringSync('x');
    expect(utf8.encode(p.basename(pf.file.path)).length, lessThanOrEqualTo(255));
    expect(p.basename(pf.target), '${'\u00e9' * 120}.mp3');
    await pf.commit();
  });

  test('sweep removes parts, keeps finished files and non-files', () async {
    final a = await PartFile.reserve(dir.path, 'a', 'mp3');
    a.file.writeAsStringSync('half'); // crashed job: its part is left
    File(p.join(dir.path, 'c.mp3.part')).writeAsStringSync('old');
    File(p.join(dir.path, 'done.mp3')).writeAsStringSync('ok');
    Directory(p.join(dir.path, 'sub.part')).createSync(); // not a file: left alone

    await PartFile.sweep(dir);
    expect(names(), ['done.mp3', 'sub.part']);
    await PartFile.sweep(Directory(p.join(dir.path, 'missing'))); // a folder that is not there: no error
    await a.abort();
  });

  test('partTarget and isPartPath', () {
    expect(isPartPath('/x/a.mp3.part'), isTrue);
    expect(isPartPath('/x/a.part.mp3'), isFalse);
    expect(partTarget('/x/a.mp3.part'), '/x/a.mp3');
    expect(partTarget('/x/a.mp3'), '/x/a.mp3');
  });
}
