import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/audio/audio_backend.dart' show TransitionMode;
import 'package:codecore/services/audio/equalizer.dart' show EqPreset;
import 'package:codecore/services/online/youtube_service.dart'
    show AudioQuality, DownloadFormat;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every `AppSettings` field away from its default (shared with settings_roundtrip_test).
/// The fixtures `test/fixtures/prefs/1.9.0*.json` were produced by tag v1.9.0 writing exactly this.
const kNonDefaultSettings = AppSettings(
  theme: 'oled',
  accent: 'rosso',
  fontScale: 1.15,
  compactMode: true,
  reducedMotion: true,
  spinCover: true,
  pauseOnZeroVolume: true,
  blurredChrome: true,
  closeToTray: true,
  language: 'de',
  autoEnrich: false,
  autoLyrics: false,
  deezerMeta: false,
  acoustId: false,
  creditsDetails: false,
  romanization: false,
  autoCuriosities: false,
  enrichOnMetered: true,
  showUndoSnackbar: false,
  deviceName: 'Test device',
  jamLatencyMs: 300,
  normalizeVolume: true,
  receiveFromLan: true,
  librarySort: 'alpha',
  librarySortAscending: true,
  playlistSorts: {'1': 'alpha:asc'},
  podcastEpisodeOrder: {'https://example.test/feed.xml': 'oldest'},
  playlistShuffles: {'1': 'plus', 'smart:2': 'shuffle'},
  smartMixOff: {2, 5},
  libraryGrid: true,
  libraryDensity: 2,
  recentSearches: ['alpha', 'beta'],
  ytNoticeSeen: true,
  onboardingDone: true,
  recordHistory: false,
  suggestContinueHere: false,
  downloadParallel: 3,
  downloadRateLimitKBps: 500,
  downloadFormat: DownloadFormat.mp3Low,
  downloadQuality: AudioQuality.low,
  streamQuality: AudioQuality.low,
  streamCacheMb: 4096,
  offlineAuto: true,
  offlineLists: ['favorites'],
  offlineCapMb: 4096,
  offlinePlaylists: ['s:3', 'p:abc'],
  resumeDevices: ['AA:BB:CC:DD:EE:FF'],
  offlineBatteryNoticeSeen: true,
  downloadLocation: '/music/test',
  autoBackup: true,
  backupFolder: '/backup/test',
  storageMode: StorageMode.device,
  prefetchOnMobile: false,
  importSureThreshold: 0.9,
  importReviewThreshold: 0.7,
  playbackSpeed: 1.5,
  eqEnabled: true,
  karaokeOn: true,
  showKaraoke: false,
  karaokeLevel: 0.9,
  eqSpeaker: EqProfile(preset: EqPreset.bass, custom: [1.5, -2.0]),
  eqHeadphones: EqProfile(preset: EqPreset.voice, custom: [0.5]),
  transition: TransitionMode.crossfade,
  crossfadeSeconds: 10,
  crossfadePlainInAlbum: false,
  writeTagsToFiles: true,
  tagsAlsoInFile: false,
  writeTagsAfterDownload: false,
  shufflePlus: true,
  shufflePlusEvery: 8,
  shufflePlusUnmeteredOnly: false,
  radioCountry: 'IT',
  radioRegion: 'Lazio',
  chartCountry: 'IT',
  radioOnlyCountry: true,
  iconFollow: IconFollow.on,
);

/// The preferences of a 1.9.0 install: `{key: {"t": type, "v": value}}`. [android]: the file as the Android XML
/// names it (`flutter.` prefix), where the keys of `SharedPreferencesAsync` stay without prefix.
Map<String, Object> loadPrefsFixture({bool android = false}) {
  final raw = jsonDecode(File('test/fixtures/prefs/1.9.0${android ? '_android' : ''}.json').readAsStringSync())
      as Map<String, dynamic>;
  return {
    for (final e in raw.entries)
      e.key: switch ((e.value as Map)['t']) {
        'double' => ((e.value as Map)['v'] as num).toDouble(),
        'list' => [for (final s in (e.value as Map)['v'] as List) '$s'],
        _ => (e.value as Map)['v'] as Object,
      },
  };
}

/// The keys `SharedPreferencesAsync` keeps without the `flutter.` prefix (jam_gate, jam_friends).
const kAsyncPrefsKeys = {'jamBlocked', 'jamSuspended', 'jamFriends', 'jamAnnounceKey'};

/// What `writeSettings` leaves in the preferences for [s].
Future<Map<String, Object?>> storedBy(AppSettings s) async {
  SharedPreferences.setMockInitialValues({});
  await (await SettingsStore.open()).writeSettings(s);
  final prefs = await SharedPreferences.getInstance();
  return {for (final k in prefs.getKeys()) k: prefs.get(k)};
}

void main() {
  const typeOf = {'bool': bool, 'int': int, 'double': double, 'string': String};

  test('the desktop fixture reads into the frozen AppSettings (same preferences written back as the frozen one)', () async {
    final fixture = loadPrefsFixture();
    SharedPreferences.setMockInitialValues(fixture);
    final read = (await SettingsStore.open()).readSettings();
    final expected = await storedBy(kNonDefaultSettings);
    expect(await storedBy(read), expected);
    // Every key writeSettings produces is in the fixture with that very value.
    for (final e in expected.entries) {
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
    expect(bare.length, android.length - kAsyncPrefsKeys.length);
    SharedPreferences.setMockInitialValues(bare);
    final read = (await SettingsStore.open()).readSettings();
    expect(await storedBy(read), await storedBy(kNonDefaultSettings));
    // The same keys and values as the desktop fixture.
    final desktop = loadPrefsFixture();
    expect({...bare, for (final k in kAsyncPrefsKeys) k: android[k]}, desktop);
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
