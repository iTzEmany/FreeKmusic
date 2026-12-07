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

  test('concurrent reserve of one name gives distinct names and distinct parts', () async {
    final all = await Future.wait([for (var i = 0; i < 20; i++) PartFile.reserve(dir.path, 'song', 'mp3')]);
    expect({for (final f in all) f.target}.length, 20);
    expect({for (final f in all) f.file.path}.length, 20);
    expect(all.map((f) => p.basename(f.target)), containsAll(['song.mp3', 'song (2).mp3', 'song (20).mp3']));
    for (final f in all) {
      expect(File(f.target).existsSync(), isTrue); // the name is held by a placeholder
    }
  });

  test('reserve skips a name that is taken and keeps its content', () async {
    File(p.join(dir.path, 'song.mp3')).writeAsStringSync('mine');
    final pf = await PartFile.reserve(dir.path, 'song', 'mp3', jobId: 'j1');
    expect(p.basename(pf.target), 'song (2).mp3');
    expect(p.basename(pf.file.path), 'song (2).mp3.jobj1.part');
    expect(File(p.join(dir.path, 'song.mp3')).readAsStringSync(), 'mine');
  });

  test('commit replaces the placeholder with the part', () async {
    final pf = await PartFile.reserve(dir.path, 'song', 'mp3');
    pf.file.writeAsStringSync('bytes');
    final done = await pf.commit();
    expect(done.path, pf.target);
    expect(done.readAsStringSync(), 'bytes');
    expect(names(), ['song.mp3']);
  });

  test('abort removes the part and the placeholder but not a file that was there', () async {
    File(p.join(dir.path, 'song.mp3')).writeAsStringSync('mine');
    final pf = await PartFile.reserve(dir.path, 'song', 'mp3');
    pf.file.writeAsStringSync('half');
    await pf.abort();
    expect(names(), ['song.mp3']);
  });

  test('sweep removes parts and empty placeholders, keeps finished files and non-empty ones', () async {
    final a = await PartFile.reserve(dir.path, 'a', 'mp3'); // crashed job: empty placeholder + part
    a.file.writeAsStringSync('half');
    final b = await PartFile.reserve(dir.path, 'b', 'mp3');
    b.file.writeAsStringSync('half');
    File(b.target).writeAsStringSync('real'); // somebody wrote the final name: kept
    File(p.join(dir.path, 'c.mp3.part')).writeAsStringSync('old');
    File(p.join(dir.path, 'c.mp3')).writeAsStringSync(''); // a plain part never takes its target with it
    File(p.join(dir.path, 'done.mp3')).writeAsStringSync('ok');
    Directory(p.join(dir.path, 'sub.part')).createSync(); // not a file: left alone

    await PartFile.sweep(dir);
    expect(a.file.existsSync(), isFalse);
    expect(names(), ['b.mp3', 'c.mp3', 'done.mp3', 'sub.part']);
    await PartFile.sweep(Directory(p.join(dir.path, 'missing'))); // a folder that is not there: no error
  });

  test('partTarget and isPartPath', () {
    expect(isPartPath('/x/a.mp3.part'), isTrue);
    expect(partTarget('/x/a.mp3.part'), '/x/a.mp3');
    expect(partTarget('/x/a.mp3'), '/x/a.mp3');
  });
}
