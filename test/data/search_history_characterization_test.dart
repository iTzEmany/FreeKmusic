import 'package:codecore/data/settings/pref_keys.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/settings_fixture.dart' show storedBy;

// Characterization (230.6): today there is ONE search history, `recentSearches`, written by the
// online search only. Phase 236 splits it per source (F-1513): the key and these tests change then.
void main() {
  test('recentSearches is stored as a plain list, order kept, and read back equal', () async {
    final written = await storedBy(const AppSettings(recentSearches: ['queen', 'ABBA', 'abba 2']));
    expect(written[PrefKeys.recentSearches], ['queen', 'ABBA', 'abba 2']);
    SharedPreferences.setMockInitialValues({for (final e in written.entries) e.key: e.value!});
    final read = (await SettingsStore.open()).readSettings();
    expect(read.recentSearches, ['queen', 'ABBA', 'abba 2']);
  });

  test('no other settings key holds a search history', () async {
    final written = await storedBy(const AppSettings(recentSearches: ['x']));
    expect(written.keys.where((k) => k.toLowerCase().contains('search')), [PrefKeys.recentSearches, PrefKeys.recentLibrarySearches]);
  });

  test('Library history has its own key; the two never touch', () async {
    final written = await storedBy(const AppSettings(recentLibrarySearches: ['a', 'b']));
    expect(written[PrefKeys.recentLibrarySearches], ['a', 'b']);
    expect(written[PrefKeys.recentSearches], isEmpty);
    SharedPreferences.setMockInitialValues({for (final e in written.entries) e.key: e.value!});
    final read = (await SettingsStore.open()).readSettings();
    expect(read.recentLibrarySearches, ['a', 'b']);
    expect(read.recentSearches, isEmpty);
  });

  test('a history longer than 10 (hand-edited, restored) reads as 10', () async {
    final written = await storedBy(AppSettings(recentLibrarySearches: [for (var i = 0; i < 14; i++) 'q$i']));
    SharedPreferences.setMockInitialValues({for (final e in written.entries) e.key: e.value!});
    expect((await SettingsStore.open()).readSettings().recentLibrarySearches, [for (var i = 0; i < 10; i++) 'q$i']);
  });
}
