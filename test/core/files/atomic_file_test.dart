import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/files/atomic_file.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File file;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('atomic_');
    file = File('${dir.path}/a.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('writeAtomic replaces the content and leaves no temp file', () async {
    await writeAtomic(file, utf8.encode('one'));
    await writeAtomic(file, utf8.encode('two'));
    expect(file.readAsStringSync(), 'two');
    expect(dir.listSync().length, 1);
  });

  test('a kill between the temp file and the rename leaves the old file', () async {
    final j = AtomicJsonFile(file);
    await j.write({'v': 1});
    j.beforeRename = () async => throw StateError('killed');
    await expectLater(j.write({'v': 2}), throwsStateError);
    expect(await j.read(), {'v': 1});
    expect(j.tmpFile.existsSync(), isTrue); // the leftover a restart cleans
    j.beforeRename = null;
    await j.write({'v': 3}); // a leftover .tmp does not block the next write
    expect(await j.read(), {'v': 3});
  });

  test('a truncated file throws FormatException; a missing one reads null', () async {
    final j = AtomicJsonFile(file);
    expect(await j.read(), isNull);
    file.writeAsStringSync('{"v": [1, 2');
    await expectLater(j.read(), throwsFormatException);
  });

  test('concurrent writes run one at a time and the last one wins', () async {
    final j = AtomicJsonFile(file);
    await Future.wait([for (var i = 0; i < 20; i++) j.write({'v': i, 'pad': 'x' * 5000})]);
    expect((await j.read() as Map)['v'], 19);
    expect(dir.listSync().length, 1);
  });

  test('a failed write does not stop the next one', () async {
    final j = AtomicJsonFile(File('${dir.path}/missing/a.json'));
    await expectLater(j.write({'v': 1}), throwsA(isA<FileSystemException>()));
    Directory('${dir.path}/missing').createSync();
    await j.write({'v': 2});
    expect(await j.read(), {'v': 2});
  });

  test('makeBackup copies the current file to .bak, nothing when there is no file', () async {
    final j = AtomicJsonFile(file);
    expect(await j.makeBackup(), isFalse);
    await j.write({'v': 1});
    expect(await j.makeBackup(), isTrue);
    await j.write({'v': 2});
    expect(await j.readBackup(), {'v': 1});
  });

  test('makeBackup waits for a slow write queued before it: the .bak holds the new content', () async {
    final j = AtomicJsonFile(file);
    await j.write({'v': 1});
    j.beforeRename = () => Future<void>.delayed(const Duration(milliseconds: 150));
    final w = j.write({'v': 2});
    final b = j.makeBackup();
    await Future.wait([w, b]);
    expect(await j.readBackup(), {'v': 2});
  });

  test('a file holding JSON null is a bad document (FormatException), not a missing one', () async {
    file.writeAsStringSync('null');
    await expectLater(AtomicJsonFile(file).read(), throwsFormatException);
  });
}
