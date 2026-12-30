// Phase 190 fix round: first save stores everything, a damaged value is tolerated and healed, unknown enum values
// survive a save, and the invariants of AppSettings hold one field at a time.
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/backup/backup_service.dart' show pruneRetiredSettings, settingsToJson, applySettingsJson;
import 'package:codecore/data/library/track_matcher.dart' show MatchThresholds;
import 'package:codecore/services/shuffle_plus/shuffle_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/settings_fixture.dart' show kWrittenKeyCount;

Future<(SettingsStore, SharedPreferences)> _open(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return (await SettingsStore.open(), await SharedPreferences.getInstance());
}

void main() {
  test('on an empty store the first save stores every setting; a backup then carries them all', () async {
    final (store, prefs) = await _open({});
    await store.writeSettings(const AppSettings().copyWith(theme: 'oled'));
    // Every key of a full write but the ones a default leaves absent (device name, grid choice, sort direction, orders by screen).
    expect(prefs.getKeys().length, kWrittenKeyCount - 5);
    final json = settingsToJson(prefs);
    expect(json.keys, containsAll(['theme', 'autoLyrics', 'crossfadeSeconds', 'streamQuality', 'importSureThreshold']));
  });

  test('a wrong-typed value reads as the default, and the next save heals it', () async {
    final (store, prefs) = await _open({
      'theme': 5,
      'importSureThreshold': 1,
      'compactMode': 'yes',
      'libraryDensity': 'x',
      'offlineLists': 'str',
      'recentSearches': 3,
      'recentLibrarySearches': 3,
      'storageMode': 7,
    });
    final s = store.readSettings();
    expect((s.theme, s.compactMode, s.importThresholds.sure, s.libraryDensity), ('notte', false, 0.8, 1));
    await store.writeSettings(s);
    expect((prefs.getString('theme'), prefs.getBool('compactMode'), prefs.getDouble('importSureThreshold')), ('notte', false, 0.8));
    expect(prefs.getStringList('recentSearches'), isEmpty);
    expect(s.recentLibrarySearches, isEmpty);
    expect(store.readSettings().theme, 'notte');
  });

  test('a corrupt backup entry cannot stop the start: the setting is read as its default', () async {
    final (store, prefs) = await _open({});
    await applySettingsJson(prefs, {
      'theme': {'t': 'int', 'v': 5},
      'compactMode': {'t': 'string', 'v': 'yes'},
      'bogus': 'not a map',
      'fontScale': {'t': 'double', 'v': 'x'},
    });
    expect(store.readSettings().theme, 'notte');
    expect(store.readSettings().compactMode, isFalse);
  });

  test('values of an enum this version does not know survive a save', () async {
    final (store, prefs) = await _open({
      'playlistShuffles': '{"5":"smart","7":"plus"}',
      'podcastEpisodeOrder': '{"a":"sideways"}',
      'offlineLists': ['favorites', 'weekly'],
    });
    var s = store.readSettings();
    expect(s.playlistShuffles, {'7': ShuffleMode.plus});
    s = s.copyWith(
      playlistShuffles: {'7': ShuffleMode.plus, '9': ShuffleMode.shuffle},
      offlineLists: [...s.offlineLists, OfflineList.recent],
    );
    await store.writeSettings(s);
    expect(prefs.getString('playlistShuffles'), contains('"5":"smart"'));
    expect(prefs.getString('playlistShuffles'), contains('"9":"shuffle"'));
    expect(prefs.getString('podcastEpisodeOrder'), '{"a":"sideways"}');
    expect(prefs.getStringList('offlineLists'), ['favorites', 'recent', 'weekly']);
  });

  test('pruneRetiredSettings by default keeps the six per-track keys', () async {
    const six = ['manualRomanization', 'handWrittenLyrics', 'unsyncedLyrics', 'reviewDismissed', 'reviewChecked', 'notDuplicates'];
    final (_, prefs) = await _open({for (final k in six) k: '[]'});
    await pruneRetiredSettings(prefs);
    for (final k in six) {
      expect(prefs.containsKey(k), isTrue, reason: k);
    }
  });

  test('libraryGrid without libraryGridChosen (an older save) reads as no choice', () async {
    final (store, _) = await _open({'libraryGrid': true});
    expect(store.readSettings().libraryGrid, isNull);
    final (store2, _) = await _open({'libraryGrid': true, 'libraryGridChosen': true});
    expect(store2.readSettings().libraryGrid, isTrue);
  });

  test('an empty device name is not stored', () async {
    final (store, prefs) = await _open({'deviceName': 'Old'});
    await store.writeSettings(const AppSettings(deviceName: ''));
    expect(prefs.containsKey('deviceName'), isFalse);
    expect(store.readSettings().deviceName, isNull);
  });

  group('every range holds one field at a time', () {
    AppSettings base() => const AppSettings();
    final cases = <String, (AppSettings Function(num), num, num, num, num Function(AppSettings))>{
      // name: (build, below min, min, max, above max) read back through [get]
      'offlineCapMb': ((v) => base().copyWith(offlineCapMb: v.toInt()), 255, 256, 32768, (s) => s.offlineCapMb),
      'karaokeLevel': ((v) => base().copyWith(karaokeLevel: v.toDouble()), -0.1, 0.0, 1.0, (s) => s.karaokeLevel),
      'playbackSpeed': ((v) => base().copyWith(playbackSpeed: v.toDouble()), 0.4, 0.5, 2.0, (s) => s.playbackSpeed),
      'streamCacheMb': ((v) => base().copyWith(streamCacheMb: v.toInt()), 255, 256, 8192, (s) => s.streamCacheMb),
      'downloadParallel': ((v) => base().copyWith(downloadParallel: v.toInt()), 0, 1, 3, (s) => s.downloadParallel),
      'libraryDensity': ((v) => base().copyWith(libraryDensity: v.toInt()), -1, 0, 2, (s) => s.libraryDensity),
      'crossfadeSeconds': ((v) => base().copyWith(crossfadeSeconds: v.toInt()), 1, 2, 12, (s) => s.crossfadeSeconds),
      'shufflePlusEvery': ((v) => base().copyWith(shufflePlusEvery: v.toInt()), 2, 3, 10, (s) => s.shufflePlusEvery),
    };
    for (final e in cases.entries) {
      test(e.key, () {
        final (build, below, min, max, get) = e.value;
        expect(get(build(below)), min, reason: 'below');
        expect(get(build(min)), min);
        expect(get(build(max)), max);
        final above = max + (max is int || max >= 100 ? 1 : 0.1);
        expect(get(build(above)), max, reason: 'above');
      });
    }

    test('thresholds: one field out of range is brought in, a legal pair is kept', () {
      final low = base().copyWith(importThresholds: const MatchThresholds(sure: 0.30, review: 0.30));
      expect(low.importThresholds.sure, 0.35);
      expect(low.importThresholds.review, 0.30);
      final high = base().copyWith(importThresholds: const MatchThresholds(sure: 0.99, review: 0.5));
      expect(high.importThresholds.sure, 0.98);
      expect(base().copyWith(importThresholds: const MatchThresholds(sure: 0.6, review: 0.55)).importThresholds.review, 0.55);
    });
  });

  test('D-1549: a restored `playerBars` is ignored on a computer and applied on Android', () async {
    addTearDown(() => debugIsDesktopOverride = null);
    SharedPreferences.setMockInitialValues({'playerBars': true});
    final prefs = await SharedPreferences.getInstance();
    const backup = {'playerBars': {'t': 'bool', 'v': false}};
    debugIsDesktopOverride = true;
    await applySettingsJson(prefs, backup);
    expect(prefs.getBool('playerBars'), isTrue);
    debugIsDesktopOverride = false;
    await applySettingsJson(prefs, backup);
    expect(prefs.getBool('playerBars'), isFalse);
  });
}
