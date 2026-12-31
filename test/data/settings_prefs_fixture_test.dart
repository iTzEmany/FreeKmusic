import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/platform.dart' show isDesktop;
import 'package:codecore/data/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/settings_fixture.dart';

// Fixture provenance: of the keys in test/fixtures/prefs/1.9.0*.json only the 79 written by v1.9.0 `writeSettings` (kWrittenKeyCount is 81 without the newer keys: the five `mobileData.*` instead of the old four, see migratedFromFixture)
// were generated (tool/fixture_generators/gen_181_prefs_test.dart). The other keys (jam, history, offline, onboarding flags and the like,
// written by other v1.9.0 classes) are HAND-ASSEMBLED from the key names the v1.9.0 sources read: no generator drives those writers.

void main() {
  const typeOf = {'bool': bool, 'int': int, 'double': double, 'string': String};

  test('the desktop fixture reads into the frozen AppSettings (same preferences written back as the frozen one)', () async {
    final fixture = loadPrefsFixture();
    SharedPreferences.setMockInitialValues(fixture);
    await migrateMobileData(await SharedPreferences.getInstance()); // 185.1: the start path moves the four old keys first
    final read = (await SettingsStore.open()).readSettings();
    expect(read.playerBars, isDesktop, reason: 'no stored value: on only on a computer (D-1549)');
    final expected = await storedBy(migratedFromFixture());
    expect(await storedBy(read), expected);
    // Every key writeSettings produces is in the fixture with that very value, but the `mobileData.*` ones (1.9.0 had the four old keys).
    for (final e in expected.entries.where((e) => !e.key.startsWith('mobileData') && e.key != 'recentLibrarySearches' && e.key != 'playerBars' && e.key != 'podcastChartCountry' && e.key != 'backgroundEnrich')) {
      expect(fixture[e.key], e.value, reason: e.key);
    }
  });

  test('the Android fixture (flutter. prefix, async keys bare) reads the same', () async {
    final android = loadPrefsFixture(android: true);
    for (final k in android.keys) {
      expect(k.startsWith('flutter.'), !kAsyncPrefsKeys.contains(k), reason: k);
    }
    final bare = {
      for (final e in android.entries)
        if (e.key.startsWith('flutter.')) e.key.substring(8): e.value,
    };
    final async = kAsyncPrefsKeys.where(android.containsKey).toList(); // 1.9.0 had no jamAlways
    expect(async, hasLength(kAsyncPrefsKeys.length - 1));
    expect(bare.length, android.length - async.length);
    SharedPreferences.setMockInitialValues(bare);
    await migrateMobileData(await SharedPreferences.getInstance());
    final read = (await SettingsStore.open()).readSettings();
    expect(await storedBy(read), await storedBy(migratedFromFixture()));
    // The same keys and values as the desktop fixture.
    final desktop = loadPrefsFixture();
    expect({...bare, for (final k in async) k: android[k]}, desktop);
  });

  test('the fixture keeps the real types: string, bool, int, double and list are all there', () {
    final raw = jsonDecode(File('test/fixtures/prefs/1.9.0.json').readAsStringSync()) as Map<String, dynamic>;
    final types = {for (final v in raw.values) (v as Map)['t']};
    expect(types, {'string', 'bool', 'int', 'double', 'list'});
    final values = loadPrefsFixture();
    for (final e in raw.entries) {
      final t = (e.value as Map)['t'] as String;
      final v = values[e.key];
      if (t == 'list') {
        expect(v, isA<List<String>>(), reason: e.key);
      } else {
        expect(v.runtimeType, typeOf[t], reason: e.key);
      }
    }
  });

  test('a plugin read hands back the fixture typed as stored', () async {
    SharedPreferences.setMockInitialValues(loadPrefsFixture());
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('fontScale'), 1.15);
    expect(prefs.getInt('crossfadeSeconds'), 10);
    expect(prefs.getStringList('recentSearches'), ['alpha', 'beta']);
    expect(prefs.getBool('onboardingFinished'), isTrue);
    expect(prefs.getString('theme'), 'oled');
  });
}
