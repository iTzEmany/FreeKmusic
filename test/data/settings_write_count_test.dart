import 'package:codecore/data/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Not a direct dependency: the plugin's platform store is the only place where every `set` can be counted.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../support/settings_fixture.dart' show kNonDefaultSettings, kWrittenKeyCount;

class _CountingStore extends InMemorySharedPreferencesStore {
  // ignore: use_super_parameters
  _CountingStore(Map<String, Object> data) : super.withData(data);
  final sets = <String>[];
  final removes = <String>[];

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    sets.add(key);
    return super.setValue(valueType, key, value);
  }

  @override
  Future<bool> remove(String key) {
    removes.add(key);
    return super.remove(key);
  }
}

Future<(_CountingStore, SettingsStore)> _open(Map<String, Object> data) async {
  SharedPreferences.setMockInitialValues({});
  final counting = _CountingStore({for (final e in data.entries) 'flutter.${e.key}': e.value});
  SharedPreferencesStorePlatform.instance = counting;
  SharedPreferences.resetStatic();
  return (counting, await SettingsStore.open());
}

void main() {
  // CHAR-DEFECT F-202: flips on purpose in phase 190 (190.3: writeSettings(old, new) sets only the changed keys: 1, not 79)
  test('F-202: changing one setting rewrites every key', () async {
    final (counting, store) = await _open({});
    await store.writeSettings(kNonDefaultSettings);
    final full = counting.sets.length;
    expect(full, kWrittenKeyCount);
    expect(counting.sets.toSet().length, full, reason: 'each key once');

    counting.sets.clear();
    counting.removes.clear();
    await store.writeSettings(kNonDefaultSettings.copyWith(theme: 'notte'));
    expect(counting.sets.length, full, reason: 'one changed field, all the keys written again');
    expect(counting.removes, ['flutter.downloadOriginal'], reason: 'the legacy key is removed at every write');
  });

  // CHAR-DEFECT F-202: flips on purpose in phase 190 (an unchanged AppSettings writes nothing)
  test('F-202: writing the settings that were just read rewrites every key', () async {
    final (counting, store) = await _open({});
    await store.writeSettings(kNonDefaultSettings);
    counting.sets.clear();
    await store.writeSettings(store.readSettings());
    expect(counting.sets.length, kWrittenKeyCount);
  });

  test('the typed single-key writers set one key', () async {
    final (counting, store) = await _open({});
    await store.writeSidePanel('queue');
    await store.writeBackupLastAt(5);
    expect(counting.sets, ['flutter.sidePanel', 'flutter.backupLastAt']);
  });
}
