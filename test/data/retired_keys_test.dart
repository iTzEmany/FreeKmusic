import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/legacy_id_prefs_import.dart' show idKeyedPrefKeys;
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

// Phase 182.1: the mechanism is proven with a test-only key; the real list is filled by the tasks that remove a feature.
const _gone = {'testRetiredFlag'};

class _FlakyPrefs implements SharedPreferences {
  _FlakyPrefs(this.inner, this.bad);
  final SharedPreferences inner;
  final String bad;
  @override
  bool containsKey(String key) => inner.containsKey(key);
  @override
  Future<bool> remove(String key) => key == bad ? throw StateError('disk') : inner.remove(key);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test('the six per-track keys are retired (189.4): never exported, and the start prune leaves them to the import', () async {
    expect(kRetiredSettingKeys.containsAll(idKeyedPrefKeys), isTrue);
    SharedPreferences.setMockInitialValues({'reviewChecked': ['1'], 'theme': 'oled'});
    final prefs = await SharedPreferences.getInstance();
    expect(settingsToJson(prefs).keys, ['theme'], reason: 'a retired key is not exported');
    await pruneRetiredSettings(prefs);
    expect(prefs.containsKey('reviewChecked'), isTrue, reason: 'LegacyIdPrefsImport copies it into the database first, then removes it');
    await pruneRetiredSettings(prefs, keys: kRetiredSettingKeys);
    expect(prefs.containsKey('reviewChecked'), isFalse);
  });

  test('a key whose removal throws does not stop the others and nothing escapes', () async {
    SharedPreferences.setMockInitialValues({'a': 1, 'b': 2, 'c': 3, 'theme': 'oled'});
    final inner = await SharedPreferences.getInstance();
    await pruneRetiredSettings(_FlakyPrefs(inner, 'b'), keys: {'a', 'b', 'c'});
    expect(inner.getKeys(), {'b', 'theme'});
  });

  test('prune removes only the retired keys and survives odd values and missing keys', () async {
    SharedPreferences.setMockInitialValues({
      'testRetiredFlag': 'a string where a bool was',
      'theme': 'oled',
      'crossfadeSeconds': 4,
    });
    final prefs = await SharedPreferences.getInstance();
    await pruneRetiredSettings(prefs, keys: {..._gone, 'neverWritten'});
    expect(prefs.containsKey('testRetiredFlag'), isFalse);
    expect((prefs.getString('theme'), prefs.getInt('crossfadeSeconds')), ('oled', 4));
    await pruneRetiredSettings(prefs, keys: _gone); // second run: nothing to do
    expect(prefs.getKeys(), {'theme', 'crossfadeSeconds'});
  });

  test('the default list prunes nothing that is not in it', () async {
    SharedPreferences.setMockInitialValues({'theme': 'oled'});
    final prefs = await SharedPreferences.getInstance();
    await pruneRetiredSettings(prefs);
    expect(prefs.getString('theme'), 'oled');
  });

  test('a 1.9.0 backup restores without error, and once the key is retired the prune removes it', () async {
    final dir = Directory.systemTemp.createTempSync('retk');
    addTearDown(() => dir.deleteSync(recursive: true));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(File('test/fixtures/backup/v28_backup.zip'), staging);
    // Put a key of the (future) retired list in the staged settings, as a 1.9.0 backup holds it.
    final sf = File(p.join(staging.path, 'settings.json'));
    final json = jsonDecode(sf.readAsStringSync()) as Map<String, dynamic>;
    json['testRetiredFlag'] = {'t': 'bool', 'v': true};
    sf.writeAsStringSync(jsonEncode(json));
    expect(
      await applyPendingRestore(
        dbFile: File(p.join(dir.path, 'codecore.sqlite')),
        staging: staging,
        prefs: prefs,
        coversDir: Directory(p.join(dir.path, 'covers')),
        schemaVersion: kSchemaVersion,
      ),
      isTrue,
    );
    expect(prefs.getBool('testRetiredFlag'), isTrue, reason: 'not in the real list: restored as any key');
    await pruneRetiredSettings(prefs, keys: _gone);
    expect(prefs.containsKey('testRetiredFlag'), isFalse);
    expect(prefs.getString('theme'), 'oled');
  });

  test('a 1.9.0 backup holding the keys removed in phase 182 restores without error and they are gone', () async {
    final dir = Directory.systemTemp.createTempSync('retk');
    addTearDown(() => dir.deleteSync(recursive: true));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(File('test/fixtures/backup/v28_backup.zip'), staging);
    final sf = File(p.join(staging.path, 'settings.json'));
    final json = jsonDecode(sf.readAsStringSync()) as Map<String, dynamic>;
    json['shazamAutoDownload'] = {'t': 'bool', 'v': true};
    json['exportifyRemindDays'] = {'t': 'int', 'v': 14};
    json['exportifySnoozeUntil'] = {'t': 'int', 'v': 1700000000000};
    json['exportifyOpenedAt'] = {'t': 'int', 'v': 1700000000000};
    sf.writeAsStringSync(jsonEncode(json));
    expect(
      await applyPendingRestore(
        dbFile: File(p.join(dir.path, 'codecore.sqlite')),
        staging: staging,
        prefs: prefs,
        coversDir: Directory(p.join(dir.path, 'covers')),
        schemaVersion: kSchemaVersion,
      ),
      isTrue,
    );
    for (final k in ['shazamAutoDownload', 'exportifyRemindDays', 'exportifySnoozeUntil', 'exportifyOpenedAt']) {
      expect(prefs.containsKey(k), isFalse, reason: k);
    }
    expect(prefs.getString('theme'), 'oled');
  });
}
