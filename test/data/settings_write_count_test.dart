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
  // F-202 (flipped in 190.3): a save sets only the keys that differ from what is stored.
  test('F-202: changing one setting sets one key', () async {
    final (counting, store) = await _open({});
    await store.writeAllSettings(kNonDefaultSettings);
    expect(counting.sets.length, kWrittenKeyCount);
    expect(counting.sets.toSet().length, kWrittenKeyCount, reason: 'each key once');
    expect(counting.removes, ['flutter.downloadOriginal'], reason: 'the legacy key is removed by a write-all');

    counting.sets.clear();
    counting.removes.clear();
    await store.writeSettings(kNonDefaultSettings.copyWith(theme: 'notte'));
    expect(counting.sets, ['flutter.theme']);
    expect(counting.removes, isEmpty);
  });

  test('the first save on an empty store sets every key; the next one only what changed', () async {
    final (counting, store) = await _open({});
    await store.writeSettings(const AppSettings());
    expect(counting.sets.toSet().length, greaterThan(70), reason: 'every setting is stored, as 1.9.0 did');
    counting.sets.clear();
    await store.writeSettings(const AppSettings());
    expect(counting.sets, isEmpty);
    await store.writeSettings(const AppSettings(theme: 'oled'));
    expect(counting.sets, ['flutter.theme']);
  });

  test('a wrong-typed value is written back even when it reads as the default', () async {
    final (counting, store) = await _open({'compactMode': 'yes'});
    await store.writeSettings(store.readSettings());
    expect(counting.sets, contains('flutter.compactMode'));
  });

  test('F-202: settings equal to the stored ones write nothing; a collection compares by content', () async {
    final (counting, store) = await _open({});
    await store.writeAllSettings(kNonDefaultSettings);
    counting.sets.clear();
    counting.removes.clear();
    await store.writeSettings(store.readSettings());
    await store.writeSettings(kNonDefaultSettings.copyWith(recentSearches: [...kNonDefaultSettings.recentSearches]));
    expect(counting.sets, isEmpty);
    expect(counting.removes, isEmpty);
    await store.writeSettings(kNonDefaultSettings.copyWith(recentSearches: ['x']));
    expect(counting.sets, ['flutter.recentSearches']);
  });

  test('an explicit old value is what the diff is made against', () async {
    final (counting, store) = await _open({});
    await store.writeAllSettings(kNonDefaultSettings);
    counting.sets.clear();
    await store.writeSettings(kNonDefaultSettings, old: kNonDefaultSettings.copyWith(accent: 'x', fontScale: 2));
    expect(counting.sets.toSet(), {'flutter.accent', 'flutter.fontScale'});
  });

  test('F-1204: clearing the grid choice removes both keys; clearing the sort direction removes its key', () async {
    final (counting, store) = await _open({});
    await store.writeAllSettings(kNonDefaultSettings);
    expect(store.readSettings().libraryGrid, isNotNull);
    counting.removes.clear();
    await store.writeSettings(store.readSettings().copyWith(clearLibraryGrid: true, clearLibrarySortAscending: true));
    expect(counting.removes.toSet(), {'flutter.libraryGrid', 'flutter.libraryGridChosen', 'flutter.librarySortAscending'});
    final back = store.readSettings();
    expect(back.libraryGrid, isNull);
    expect(back.librarySortAscending, isNull);
  });

  test('the typed single-key writers set one key', () async {
    final (counting, store) = await _open({});
    await store.writeSidePanel('queue');
    await store.writeBackupLastAt(5);
    expect(counting.sets, ['flutter.sidePanel', 'flutter.backupLastAt']);
  });
}
