import 'dart:async';
import 'dart:io';

import 'package:codecore/services/lyrics/json_entry_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/temp_dir.dart';

Map<String, String> _parse(Object? json) => {for (final e in (json as Map).entries) '${e.key}': '${e.value}'};

void main() {
  late File file;
  late List<String> logged;
  late DebugPrintCallback oldPrint;

  setUp(() {
    file = File(p.join(tempDir('jstore_').path, 'c.json'));
    logged = [];
    oldPrint = debugPrint;
    debugPrint = (msg, {wrapWidth}) => logged.add(msg ?? '');
  });
  tearDown(() => debugPrint = oldPrint);

  JsonEntryStore<String> open({Future<File> Function()? at}) =>
      JsonEntryStore<String>(label: 'test', file: at ?? () async => file, parse: _parse, dump: (m) => m);

  test('two loads at once share one map and the file is read once', () async {
    file.writeAsStringSync('{"1":"a"}');
    final gate = Completer<void>();
    final s = open(at: () async {
      await gate.future;
      return file;
    });
    final a = s.load(), b = s.load();
    gate.complete();
    final (ma, mb) = (await a, await b);
    expect(identical(ma, mb), isTrue);
    expect(ma, {'1': 'a'});
    await s.put('2', 'b');
    expect(identical(await s.load(), ma), isTrue);
    expect(ma, {'1': 'a', '2': 'b'});
  });

  test('the log of an unreadable file has the error type, not pieces of the file', () async {
    file.writeAsStringSync('{"title": "SECRET LYRICS here" oops}');
    expect(await open().load(), isEmpty);
    final text = logged.join('\n');
    expect(text, contains('FormatException'));
    expect(text, isNot(contains('SECRET')));
  });

  test('remove with only: a newer entry for the key stays', () async {
    final s = open();
    await s.put('1', 'old');
    final old = (await s.load())['1']!;
    await s.put('1', 'new');
    await s.remove('1', only: old);
    expect((await s.load())['1'], 'new');
    await s.remove('1', only: 'new');
    expect(await s.load(), isEmpty);
  });
}
