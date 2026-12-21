import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/lyrics/translation_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/temp_dir.dart';

void main() {
  late File file;
  var now = DateTime.fromMillisecondsSinceEpoch(1000);
  Set<int>? live;

  TranslationCache open() => TranslationCache(
    file: () async => file,
    now: () => now,
    liveIds: live == null ? null : () async => live!,
  );

  setUp(() {
    file = File(p.join(tempDir('trcache_').path, 'sub', 'cache.json'));
    now = DateTime.fromMillisecondsSinceEpoch(1000);
    live = null;
  });

  const src = ['ciao', 'mondo'];
  Future<void> save(TranslationCache c, int id, {String to = 'en', List<String> source = src}) =>
      c.put(id, to, source, synced: true, lines: [for (final l in source) l.toUpperCase()]);

  test('a saved translation is read back by a new instance; the tmp file is gone', () async {
    await save(open(), 1);
    expect(File('${file.path}.tmp').existsSync(), isFalse);
    final got = await open().get(1, 'en', src, synced: true);
    expect(got!.lines, ['CIAO', 'MONDO']);
    expect(got.synced, isTrue);
    expect(await open().get(1, 'de', src, synced: true), isNull, reason: 'other target language');
    expect(await open().get(2, 'en', src, synced: true), isNull);
  });

  test('a changed source text drops the entry, also on disk', () async {
    await save(open(), 1);
    final c = open();
    expect(await c.get(1, 'en', ['ciao', 'mondo!'], synced: true), isNull);
    expect(await c.get(1, 'en', src, synced: true), isNull);
    expect(await open().get(1, 'en', src, synced: true), isNull);
  });

  test('missing, corrupt, other-version or wrong-shape file is an empty cache', () async {
    expect(await open().get(1, 'en', src, synced: true), isNull);
    for (final raw in ['{not json', '[]', '{"v":99,"e":{"1|en":{"l":["x"],"s":true,"h":"h","at":1}}}', '{"v":1,"e":{"1|en":{"l":[1]}}}']) {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(raw);
      final c = open();
      expect(await c.get(1, 'en', src, synced: true), isNull, reason: raw);
      await save(c, 1); // and it still works afterwards
      expect(await open().get(1, 'en', src, synced: true), isNotNull);
    }
  });

  test('first load prunes entries of tracks that are gone; an empty id set is not believed', () async {
    final c = open();
    await save(c, 1);
    await save(c, 2);
    live = {};
    expect(await open().get(1, 'en', src, synced: true), isNotNull);
    live = {2};
    final pruned = open();
    expect(await pruned.get(1, 'en', src, synced: true), isNull);
    expect(await pruned.get(2, 'en', src, synced: true), isNotNull);
    expect((jsonDecode(file.readAsStringSync()) as Map)['e'], hasLength(1));
  });

  test('at most 2000 entries: the oldest go', () async {
    final entries = {
      for (var i = 1; i <= kTranslationCacheMax + 5; i++)
        '$i|en': {'l': ['x'], 's': false, 'h': 'h', 'at': i},
    };
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode({'v': kTranslationCacheVersion, 'e': entries}));
    now = DateTime.fromMillisecondsSinceEpoch(99999);
    final c = open();
    await save(c, 5000); // newest
    final saved = (jsonDecode(file.readAsStringSync()) as Map)['e'] as Map;
    expect(saved, hasLength(kTranslationCacheMax));
    expect(saved.containsKey('5000|en'), isTrue);
    expect(saved.containsKey('1|en'), isFalse);
    expect(saved.containsKey('${kTranslationCacheMax + 5}|en'), isTrue);
  });

  test('writes in a row all land (one at a time, atomic)', () async {
    final c = open();
    await Future.wait([for (var i = 1; i <= 5; i++) save(c, i)]);
    final again = open();
    for (var i = 1; i <= 5; i++) {
      expect(await again.get(i, 'en', src, synced: true), isNotNull);
    }
  });

  test('synced is part of the match: lines for timed text are not shown for plain text', () async {
    await save(open(), 1); // synced: true
    final c = open();
    expect(await c.get(1, 'en', src, synced: false), isNull);
    await c.put(1, 'en', src, synced: false, lines: ['x', 'y']);
    expect((await open().get(1, 'en', src, synced: false))!.lines, ['x', 'y']);
    expect(await open().get(1, 'en', src, synced: true), isNull);
  });

  Map<String, dynamic> stored() => (jsonDecode(file.readAsStringSync()) as Map)['e'] as Map<String, dynamic>;
  void seed(int n, {int at = 1}) {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode({
      'v': kTranslationCacheVersion,
      'e': {for (var i = 1; i <= n; i++) '$i|en': {'l': ['x'], 's': false, 'h': 'h', 'at': at + i}},
    }));
  }

  test('the entry just put survives the cap even when the clock went back', () async {
    seed(kTranslationCacheMax, at: 1000000);
    now = DateTime.fromMillisecondsSinceEpoch(10);
    final c = open();
    await save(c, 99999);
    expect(stored(), hasLength(kTranslationCacheMax));
    expect(stored().containsKey('99999|en'), isTrue);
    expect(await c.get(99999, 'en', src, synced: true), isNotNull);
  });

  test('cap boundary: exactly the cap keeps all, one more drops exactly one', () async {
    seed(kTranslationCacheMax - 1);
    await save(open(), 5000);
    expect(stored(), hasLength(kTranslationCacheMax));
    expect(stored().containsKey('1|en'), isTrue);
    await save(open(), 5001);
    expect(stored(), hasLength(kTranslationCacheMax));
    expect(stored().containsKey('1|en'), isFalse);
    expect(stored().containsKey('2|en'), isTrue);
  });

  test('one entry with a non-bool s is skipped, the others stay', () async {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode({
      'v': kTranslationCacheVersion,
      'e': {
        '1|en': {'l': ['x'], 's': 'yes', 'h': 'h', 'at': 1},
        '2|en': {'l': ['x'], 's': false, 'h': 'h', 'at': 2},
      },
    }));
    await save(open(), 3);
    expect(stored().keys.toSet(), {'2|en', '3|en'});
  });

  test('a lines-count mismatch drops the entry; a put between get and its removal is kept', () async {
    await save(open(), 1);
    final c = open();
    expect(await c.get(1, 'en', ['ciao'], synced: true), isNull);
    expect(await open().get(1, 'en', src, synced: true), isNull);
    // The race: a get that finds a stale entry and a put for the same key at once; the newer entry stays.
    await save(c, 2, source: ['a']);
    final stale = c.get(2, 'en', ['changed'], synced: true);
    final fresh = c.put(2, 'en', ['changed'], synced: true, lines: ['NEW']);
    await Future.wait([stale, fresh]);
    expect((await open().get(2, 'en', ['changed'], synced: true))!.lines, ['NEW']);
  });
}
