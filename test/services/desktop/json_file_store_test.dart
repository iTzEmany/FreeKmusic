import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../../support/temp_dir.dart';

import 'package:codecore/data/settings/json_file_store.dart';
import 'package:codecore/data/settings/settings_store.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/settings_fixture.dart' show kNonDefaultSettings;

void main() {
  late Directory dir;
  late File settings, bak, plugin;
  final stores = <JsonFileStore>[];
  final saves = <Object>[];
  var clockOf = DateTime.now; // the store's clock: real, or a fakeAsync clock inside a timing test
  const quick = Duration(milliseconds: 20);

  setUp(() {
    dir = tempDir();
    addTearDown(() async {
      for (final s in stores) {
        await s.close(); // no timer of this test may write into the next one's (deleted) folder
      }
      stores.clear();
    });
    settings = File('${dir.path}/settings.json');
    bak = File('${dir.path}/settings.json.bak');
    plugin = File('${dir.path}/shared_preferences.json');
  });
  tearDown(() {
    desktopSettingsFile = null;
    SharedPreferences.setMockInitialValues({});
  });

  Future<JsonFileStore> open({Duration debounce = quick, bool Function()? playing}) async {
    final s = await JsonFileStore.open(dir, debounce: debounce, isPlaying: playing);
    stores.add(s);
    return s;
  }
  Map valuesOnDisk([File? f]) => (jsonDecode((f ?? settings).readAsStringSync()) as Map)['values'] as Map;
  List<String> corrupt() => [
    for (final e in dir.listSync()) if (e.path.contains('.corrupt-')) e.path,
  ];
  String doc(Map values) => jsonEncode({'format': 1, 'savedAt': 1, 'values': values});

  test('a fresh folder: empty, no notice, nothing written until a change', () async {
    final s = await open();
    expect(s.keys, isEmpty);
    expect(s.notice, isNull);
    expect(settings.existsSync(), isFalse);
  });

  test('every value type round-trips, doubles stay doubles, lists stay List<String>', () async {
    final s = await open();
    await s.setBool('b', true);
    await s.setInt('i', 7);
    await s.setDouble('d', 1.0);
    await s.setString('s', 'x');
    await s.setStringList('l', ['3', '9']);
    await s.flush();
    final r = await open();
    expect(r.getBool('b'), true);
    expect(r.getInt('i'), 7);
    expect(r.get('d'), isA<double>());
    expect(r.getDouble('d'), 1.0);
    expect(r.getString('s'), 'x');
    expect(r.getStringList('l'), ['3', '9']);
    expect(r.getInt('s'), isNull); // wrong type reads as absent
  });

  Future<JsonFileStore> fakeClockStore({bool Function()? playing}) async {
    clockOf = DateTime.now;
    saves.clear();
    final s = await JsonFileStore.open(
      dir,
      now: () => clockOf(),
      isPlaying: playing,
      writer: (json) async => saves.add(json), // no file I/O under fakeAsync
    );
    stores.add(s);
    return s;
  }

  test('saves are grouped: 500 ms after the last change, restarted by each change (fake clock)', () async {
    final s = await fakeClockStore();
    fakeAsync((fa) {
      clockOf = fa.getClock(DateTime(2026)).now;
      s.setInt('a', 1);
      fa.elapse(const Duration(milliseconds: 300));
      s.setInt('a', 2); // restarts the wait
      fa.elapse(const Duration(milliseconds: 400));
      expect(saves.length, 0);
      fa.elapse(const Duration(milliseconds: 150));
      expect(saves.length, 1);
    });
    clockOf = DateTime.now;
    await s.flush();
    expect(((saves.single as Map)['values']), {'a': 2});
  });

  test('during playback a save waits for 2 s since the last one (fake clock)', () async {
    final s = await fakeClockStore(playing: () => true);
    fakeAsync((fa) {
      clockOf = fa.getClock(DateTime(2026)).now;
      s.setInt('a', 1);
      fa.elapse(const Duration(milliseconds: 500));
      expect(saves.length, 1);
      s.setInt('a', 2);
      fa.elapse(const Duration(milliseconds: 1900)); // 1.9 s after the last save
      expect(saves.length, 1);
      fa.elapse(const Duration(milliseconds: 200));
      expect(saves.length, 2);
    });
    clockOf = DateTime.now;
    await s.flush();
  });

  test('a store that keeps changing is still saved every 5 s (no starvation, exact times)', () async {
    final s = await fakeClockStore();
    final t0 = DateTime(2026).millisecondsSinceEpoch;
    fakeAsync((fa) {
      clockOf = fa.getClock(DateTime(2026)).now;
      for (var i = 0; i < 30; i++) {
        s.setInt('a', i);
        fa.elapse(const Duration(milliseconds: 400));
      }
      // The first change waits 5 s (the cap), the next one is dirty from 5.2 s on: due at 10.2 s.
      expect([for (final j in saves) (j as Map)['savedAt'] as int? ?? 0].map((t) => t - t0), [5000, 10200]);
    });
    clockOf = DateTime.now;
    await s.flush();
  });

  test('a writer that keeps failing is retried with a growing wait, not in a loop; the next success is saved', () async {
    var attempts = 0, failing = true;
    final s = await JsonFileStore.open(
      dir,
      now: () => clockOf(),
      writer: (json) async {
        attempts++;
        if (failing) throw const FileSystemException('disk full');
        saves.add(json);
      },
    );
    stores.add(s);
    saves.clear();
    fakeAsync((fa) {
      clockOf = fa.getClock(DateTime(2026)).now;
      s.setInt('a', 1);
      fa.elapse(const Duration(seconds: 60));
      expect(attempts, inInclusiveRange(3, 8), reason: 'debounce 0.5 s, then 1, 2, 4... s apart');
      final before = attempts;
      failing = false;
      fa.elapse(const Duration(seconds: 40)); // the longest wait is 30 s
      expect(attempts, before + 1);
      expect(((saves.single as Map)['values']), {'a': 1});
      fa.elapse(const Duration(seconds: 60));
      expect(attempts, before + 1, reason: 'saved: nothing is pending any more');
    });
    clockOf = DateTime.now;
  });

  test('settings.json missing but a .bak present: the .bak wins over the plugin file, with a notice, and is written back', () async {
    bak.writeAsStringSync(doc({'a': 5}));
    plugin.writeAsStringSync(jsonEncode({'flutter.a': 9, 'flutter.b': 1}));
    final s = await open();
    expect(s.getInt('a'), 5);
    expect(s.getInt('b'), isNull);
    expect(s.notice, 'settings_restored_from_backup');
    expect(valuesOnDisk(), {'a': 5});
  });

  test('a non-finite double is refused and never poisons the file; a loaded 1e999 is dropped', () async {
    final s = await open();
    await s.setInt('keep', 1);
    expect(await s.setDouble('v', double.nan), isFalse);
    expect(await s.setDouble('w', double.infinity), isFalse);
    expect(s.getDouble('v'), isNull);
    await s.flush();
    expect(valuesOnDisk(), {'keep': 1});
    await s.close();
    settings.writeAsStringSync('{"format":1,"values":{"keep":1,"big":1e999}}');
    final r = await open();
    expect(r.keys.toSet(), {'keep'});
    await r.setInt('z', 2);
    await r.flush();
    expect(valuesOnDisk(), {'keep': 1, 'z': 2});
  });

  test('flush waits for a write already in flight (the debounce fired, the writer is slow)', () async {
    late final Completer<void> gate; // made inside fakeAsync, so its callbacks run on the fake microtask queue
    clockOf = DateTime.now;
    saves.clear();
    final s = await JsonFileStore.open(dir, now: () => clockOf(), writer: (json) async {
      await gate.future;
      saves.add(json);
    });
    stores.add(s);
    fakeAsync((fa) {
      clockOf = fa.getClock(DateTime(2026)).now;
      gate = Completer<void>();
      s.setInt('a', 1);
      fa.elapse(const Duration(milliseconds: 1500)); // the timer fired: the write is in flight
      var done = false;
      s.flush().then((_) => done = true);
      fa.flushMicrotasks();
      expect(done, isFalse);
      gate.complete();
      fa.flushMicrotasks();
      expect(done, isTrue);
      expect(saves.length, 1);
    });
    clockOf = DateTime.now;
  });

  test('a change made while writes fail does not pull the retry before the backoff already scheduled', () async {
    var attempts = 0;
    clockOf = DateTime.now;
    final s = await JsonFileStore.open(dir, debounce: const Duration(milliseconds: 100), now: () => clockOf(),
        writer: (json) async {
      attempts++;
      throw const FileSystemException('disk full');
    });
    stores.add(s);
    fakeAsync((fa) {
      clockOf = fa.getClock(DateTime(2026)).now;
      s.setInt('a', 1);
      fa.elapse(const Duration(milliseconds: 100)); // attempt 1, next wait 200
      fa.elapse(const Duration(milliseconds: 200)); // attempt 2, next wait 400
      fa.elapse(const Duration(milliseconds: 400)); // attempt 3, next wait 800
      expect(attempts, 3);
      s.setInt('b', 2); // the plain debounce would retry in 100 ms
      fa.elapse(const Duration(milliseconds: 300));
      expect(attempts, 3);
      fa.elapse(const Duration(milliseconds: 600));
      expect(attempts, 4);
    });
    clockOf = DateTime.now;
  });

  test('a settings.json holding null is corrupt like any bad document: set aside, notice', () async {
    settings.writeAsStringSync('null');
    final s = await open();
    expect(s.notice, 'settings_reset');
    expect(corrupt(), isNotEmpty);
  });

  final isRoot = Platform.isWindows || Process.runSync('id', ['-u']).stdout.toString().trim() == '0';
  test('a read I/O error is not corruption: file kept in place, not renamed, not overwritten; memory uses the .bak',
      () async {
    settings.writeAsStringSync(doc({'a': 1}));
    bak.writeAsStringSync(doc({'a': 0, 'b': 2}));
    Process.runSync('chmod', ['000', settings.path]);
    addTearDown(() => Process.runSync('chmod', ['644', settings.path]));
    final s = await JsonFileStore.open(dir, debounce: quick, ioRetryDelay: Duration.zero);
    stores.add(s);
    expect(corrupt(), isEmpty);
    expect(s.getInt('a'), 0); // from the .bak
    expect(s.notice, 'settings_restored_from_backup');
    await s.makeBackup(); // blocked: no copy of a file that could not be read
    Process.runSync('chmod', ['644', settings.path]);
    expect(valuesOnDisk(), {'a': 1}, reason: 'nothing was written over it');
    expect(valuesOnDisk(bak), {'a': 0, 'b': 2});
    await s.setInt('c', 3); // an explicit change lifts the block
    await s.flush();
    expect(valuesOnDisk(), {'a': 0, 'b': 2, 'c': 3});
  }, skip: isRoot ? 'permissions do not stop root (or Windows)' : false);

  test('a read I/O error is retried exactly 3 times; a makeBackup after the file is readable again still copies nothing until a change',
      () async {
    settings.writeAsStringSync(doc({'a': 1}));
    bak.writeAsStringSync(doc({'a': 0}));
    Process.runSync('chmod', ['000', settings.path]);
    addTearDown(() => Process.runSync('chmod', ['644', settings.path]));
    final printed = <String>[];
    final old = debugPrint;
    debugPrint = (m, {wrapWidth}) => printed.add(m ?? '');
    final JsonFileStore s;
    try {
      s = await JsonFileStore.open(dir, debounce: quick, ioRetryDelay: Duration.zero);
    } finally {
      debugPrint = old;
    }
    stores.add(s);
    expect(printed.where((l) => l.contains('settings file read failed')).length, 3);
    Process.runSync('chmod', ['644', settings.path]); // readable now, but never read: still blocked
    await s.makeBackup();
    expect(valuesOnDisk(bak), {'a': 0});
    await s.setInt('c', 3);
    await s.makeBackup();
    expect(valuesOnDisk(bak), {'a': 0, 'c': 3});
  }, skip: isRoot ? 'permissions do not stop root (or Windows)' : false);

  test('close cancels the timer: a change after it is never written, and no write lands in a deleted folder', () async {
    final s = await open(debounce: const Duration(milliseconds: 30));
    await s.setInt('a', 1);
    await s.close();
    await s.setInt('a', 2);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(valuesOnDisk(), {'a': 1});
  });

  test('flush writes at once, and concurrent sets and flushes end with the last value', () async {
    final s = await open(debounce: const Duration(seconds: 30));
    await Future.wait([
      for (var i = 0; i < 30; i++) () async {
        await s.setInt('n', i);
        await s.flush();
      }(),
    ]);
    await s.setInt('n', 99);
    await s.flush();
    expect(valuesOnDisk(), {'n': 99});
    expect(dir.listSync().length, 1);
  });

  test('migration: only flutter. keys, prefix stripped, plugin file untouched, migratedFrom set', () async {
    final text = jsonEncode({
      'flutter.theme': 'oled',
      'flutter.volume': 0.5,
      'flutter.count': 3,
      'flutter.on': true,
      'flutter.ids': ['1', '2'],
      'asyncKey': 'not ours',
      'flutter.weird': {'a': 1},
    });
    plugin.writeAsStringSync(text);
    final s = await open();
    expect(s.notice, isNull);
    expect(s.getString('theme'), 'oled');
    expect(s.getDouble('volume'), 0.5);
    expect(s.getInt('count'), 3);
    expect(s.getBool('on'), true);
    expect(s.getStringList('ids'), ['1', '2']);
    expect(s.get('asyncKey'), isNull);
    expect(s.get('weird'), isNull);
    expect(plugin.readAsStringSync(), text);
    expect((jsonDecode(settings.readAsStringSync()) as Map)['migratedFrom'], 'shared_preferences.json');
    // a second start reads settings.json, not the plugin file
    plugin.writeAsStringSync(jsonEncode({'flutter.theme': 'changed'}));
    expect((await open()).getString('theme'), 'oled');
  });

  test('a truncated settings.json: set aside as .corrupt-<ms>, read from .bak, notice, file rewritten', () async {
    final good = doc({'a': 1});
    bak.writeAsStringSync(doc({'a': 5}));
    settings.writeAsStringSync(good.substring(0, good.length ~/ 2));
    final s = await open();
    expect(s.getInt('a'), 5);
    expect(s.notice, 'settings_restored_from_backup');
    expect(corrupt().length, 1);
    expect(valuesOnDisk(), {'a': 5});
  });

  test('settings.json and .bak both broken: the plugin file, then empty with a notice', () async {
    settings.writeAsStringSync('{"values": ');
    bak.writeAsStringSync('nope');
    plugin.writeAsStringSync(jsonEncode({'flutter.a': 2}));
    var s = await open();
    expect(s.getInt('a'), 2);
    expect(s.notice, 'settings_restored_from_plugin');
    settings.writeAsStringSync('');
    bak.writeAsStringSync('');
    plugin.deleteSync();
    s = await open();
    expect(s.keys, isEmpty);
    expect(s.notice, 'settings_reset');
    expect(corrupt(), isNotEmpty);
  });

  test('empty settings.json, valid JSON of the wrong shape, and a wrong-typed value never crash', () async {
    for (final bad in ['', '[1,2]', '"x"', '{"values": [1]}', '{"format": 1}']) {
      settings.writeAsStringSync(bad);
      final s = await open();
      expect(s.keys, isEmpty, reason: bad);
      expect(s.notice, 'settings_reset', reason: bad);
    }
    settings.writeAsStringSync(doc({'ok': 1, 'map': {'x': 1}, 'mixed': [1, 'a'], 'nul': null}));
    final s = await open();
    expect(s.keys.toSet(), {'ok'});
    expect(s.notice, isNull);
  });

  test('a leftover settings.json.tmp is removed and the old file wins', () async {
    settings.writeAsStringSync(doc({'a': 1}));
    File('${dir.path}/settings.json.tmp').writeAsStringSync('{"values": {"a": 2');
    final s = await open();
    expect(s.getInt('a'), 1);
    expect(File('${dir.path}/settings.json.tmp').existsSync(), isFalse);
  });

  test('makeBackup copies a started file to .bak; a plugin file with a broken copy: plugin left for hand recovery', () async {
    final s = await open();
    await s.setInt('a', 1);
    await s.makeBackup();
    expect(valuesOnDisk(bak), {'a': 1});
    plugin.writeAsStringSync('garbage');
    settings.deleteSync();
    bak.deleteSync();
    final r = await open();
    expect(r.notice, 'settings_reset');
    expect(plugin.readAsStringSync(), 'garbage');
  });

  test('through SharedPreferences: services that still take it see what SettingsStore wrote (one file)', () async {
    final s = await open();
    installDesktopSettingsFile(s);
    SharedPreferences.resetStatic();
    final store = await SettingsStore.open();
    await store.writeSettings(kNonDefaultSettings);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme'), kNonDefaultSettings.theme);
    await prefs.setStringList('legacy', ['a']);
    expect(s.getStringList('legacy'), ['a']);
    await s.flush();
    SharedPreferences.resetStatic();
    installDesktopSettingsFile(await open());
    final again = await SettingsStore.open();
    final back = again.readSettings();
    expect(back.theme, kNonDefaultSettings.theme);
    expect(back.eqSpeaker.custom, kNonDefaultSettings.eqSpeaker.custom);
    expect(back.smartMixOff, kNonDefaultSettings.smartMixOff);
    expect((await SharedPreferences.getInstance()).getStringList('legacy'), ['a']);
  });
}
