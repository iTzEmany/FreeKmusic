// 190.5 (F-1203, F-1204, F-1205): saved modes are enums named like the strings saved before, and AppSettings keeps its invariants.
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/import/track_matcher.dart' show MatchThresholds;
import 'package:codecore/services/shuffle_plus/shuffle_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsStore> _open(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SettingsStore.open();
}

void main() {
  test('the enum names are the strings saved by every version so far', () {
    expect([for (final v in OfflineList.values) v.name], ['favorites', 'daylist', 'recent']);
    expect([for (final v in EpisodeOrder.values) v.name], ['newest', 'oldest']);
    expect([for (final v in ShuffleMode.values) v.name], ['off', 'shuffle', 'plus']);
  });

  test('saved modes are read by name; an unknown value is dropped', () async {
    final store = await _open({
      'playlistShuffles': '{"1":"plus","2":"nope","smart:3":"shuffle"}',
      'podcastEpisodeOrder': '{"a":"oldest","b":"sideways"}',
      'offlineLists': ['recent', 'weekly', 'favorites'],
    });
    final s = store.readSettings();
    expect(s.playlistShuffles, {'1': ShuffleMode.plus, 'smart:3': ShuffleMode.shuffle});
    expect(s.podcastEpisodeOrder, {'a': EpisodeOrder.oldest});
    expect(s.offlineLists, [OfflineList.recent, OfflineList.favorites]);
  });

  test('modes are saved as their names', () async {
    final store = await _open({});
    await store.writeSettings(const AppSettings(
      playlistShuffles: {'1': ShuffleMode.plus},
      podcastEpisodeOrder: {'a': EpisodeOrder.oldest},
      offlineLists: [OfflineList.daylist],
    ));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('playlistShuffles'), '{"1":"plus"}');
    expect(prefs.getString('podcastEpisodeOrder'), '{"a":"oldest"}');
    expect(prefs.getStringList('offlineLists'), ['daylist']);
  });

  test('copyWith clears the nullable fields and the stored choice goes with them', () async {
    final store = await _open({});
    const set = AppSettings(libraryGrid: true, librarySortAscending: false, deviceName: 'Phone');
    final cleared = set.copyWith(clearLibraryGrid: true, clearLibrarySortAscending: true, clearDeviceName: true);
    expect((cleared.libraryGrid, cleared.librarySortAscending, cleared.deviceName), (null, null, null));
    expect(set.copyWith(theme: 'oled').libraryGrid, isTrue, reason: 'no flag, no change');
    await store.writeSettings(set);
    expect(store.readSettings().libraryGrid, isTrue);
    await store.writeSettings(cleared);
    expect(store.readSettings().libraryGrid, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('libraryGridChosen'), isFalse);
    expect(prefs.containsKey('deviceName'), isFalse);
  });

  test('copyWith and the read bring values inside their range', () async {
    final s = const AppSettings().copyWith(
      libraryDensity: 9,
      downloadParallel: 0,
      playbackSpeed: 5,
      importThresholds: const MatchThresholds(sure: 0.5, review: 0.9),
    );
    expect((s.libraryDensity, s.downloadParallel, s.playbackSpeed), (2, 1, 2.0));
    expect(s.importThresholds.sure, 0.5);
    expect(s.importThresholds.review, closeTo(0.45, 1e-9));
    final read = (await _open({'libraryDensity': 7, 'importSureThreshold': 2.0, 'importReviewThreshold': 0.1})).readSettings();
    expect(read.libraryDensity, 2);
    expect((read.importThresholds.sure, read.importThresholds.review), (0.98, 0.3));
  });
}
