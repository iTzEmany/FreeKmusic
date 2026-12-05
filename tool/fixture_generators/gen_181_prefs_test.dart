// Throwaway generator of test/fixtures/prefs/1.9.0*.json (run in the v1.9.0 worktree: flutter test tool/gen_181_prefs_test.dart).
import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/audio/audio_backend.dart' show TransitionMode;
import 'package:codecore/services/audio/equalizer.dart' show EqPreset;
import 'package:codecore/services/online/youtube_service.dart' show AudioQuality, DownloadFormat;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

// Keys SharedPreferencesAsync keeps without the `flutter.` prefix (jam_gate, jam_friends).
const asyncKeys = {'jamBlocked', 'jamSuspended', 'jamFriends', 'jamAnnounceKey'};

final Map<String, Object> extras = {
  // device
  'deviceId': '0123456789abcdef0123456789abcdef',
  'trustedDevices': '[{"id":"aaaa","name":"Other phone","fp":"bbbb"}]',
  'jamBrokers': '[{"host":"broker.example.test","port":8883,"tls":true}]',
  'jamAutoAcceptFriends': true,
  'jamNearbyScan': false,
  'jamBlePermAsked': true,
  'jamBlocked': '["x"]',
  'jamSuspended': '{}',
  'jamFriends': '[]',
  'jamAnnounceKey': 'QUJDREVGR0g',
  'customThemes': '[{"id":"t1","name":"Mine"}]',
  'checkUpdatesOnStart': true,
  'lastUpdateCheckDay': 20400,
  'flatpakNoticeShown': true,
  'moveOfferSeen': true,
  'windowBounds': '10,20,1280,720',
  'lastSeenVersion': '1.9.0',
  'storageModeD665': true,
  'enrichMark': 120,
  'recogPassAfter': '3:120',
  'recogPassDone': 3,
  'genreRereadAfter': 90,
  'genreRereadDone': 2,
  'releasesTopArtists': true,
  'releasesNotify': false,
  'releasesUnmeteredOnly': true,
  'releasesTopCardSeen': true,
  'releasesLastRunAt': 1700000000000,
  'releasesRetryAt': 1700000100000,
  'releasesLastNotifiedAt': 1700000200000,
  'shazamAutoDownload': true,
  'shazamPlaylistUuid': '11111111-2222-3333-4444-555555555555',
  'streamCacheVolume': 'vol-test',
  'backupLastAt': 1700000300000,
  'sidePanel': 'queue',
  'exportifyLastSyncAt': 1700000400000,
  'exportifyRemindDays': 30,
  'exportifySnoozeUntil': 1700000500000,
  'exportifyOpenedAt': 1700000600000,
  'savedOnlinePlaylist.https://example.test/list?id=1': '11111111-2222-3333-4444-555555555555',
  'importDownloadToo.7': true,
  'speakerJam.enabled': false,
  'speakerJam.permissionAsked': true,
  'speakerJam.answers': '{"aa:bb":true}',
  'widget.title': 'Title',
  'widget.artist': 'Artist',
  'widget.cover': '/cache/cover.jpg',
  'widget.playing': true,
  'widget.stamp': 1700000700000,
  'widget.readyAt': 1700000800000,
  'deezerGwPausedUntil': 1700000900000,
  'radioDataNoticeSeen': true,
  'radioRefreshedAt': 1700001000000,
  'scan_needs_permission': false,
  'sharedUnknownCoverFix1': true,
  'mp3DurationFix1': true,
  // marks tied to ids
  'notDuplicates': <String>['1|2', '3|4|5'],
  'reviewDismissed': <String>['11', '12'],
  'reviewChecked': <String>['13'],
  'unsyncedLyrics': <String>['14'],
  'handWrittenLyrics': <String>['15'],
  'manualRomanization': '{"16":"romaji text"}',
  'daylistSlots': '{"v":1}',
  'daylistMoodTable': '{"v":1}',
  // playback session
  'lastQueueIds': <String>['1', '2', '3'],
  'lastQueueUser': 1,
  'lastIndex': 1,
  'lastPositionMs': 42000,
  'volume': 0.8,
  'shuffle': true,
  'repeat': 'all',
  'lastContextKind': 2,
  'lastContextName': 'Test playlist',
  'lastListKey': 'library',
  'jamAside': '{"ids":[1,2],"index":0,"ms":1000,"shuffle":false,"plus":false}',
};

Object _typed(Object v) => switch (v) {
  bool() => {'t': 'bool', 'v': v},
  int() => {'t': 'int', 'v': v},
  double() => {'t': 'double', 'v': v},
  String() => {'t': 'string', 'v': v},
  List() => {'t': 'list', 'v': v},
  _ => throw StateError('$v'),
};

void main() {
  test('generate', () async {
    SharedPreferences.setMockInitialValues({});
    await (await SettingsStore.open()).writeSettings(kNonDefaultSettings);
    final prefs = await SharedPreferences.getInstance();
    final all = <String, Object>{for (final k in prefs.getKeys()) k: prefs.get(k)!, ...extras};
    final keys = all.keys.toList()..sort();
    final desktop = {for (final k in keys) k: _typed(all[k]!)};
    final android = {for (final k in keys) (asyncKeys.contains(k) ? k : 'flutter.$k'): _typed(all[k]!)};
    const enc = JsonEncoder.withIndent('  ');
    File('${Platform.environment['GEN_OUT']}/1.9.0.json').writeAsStringSync('${enc.convert(desktop)}\n');
    File('${Platform.environment['GEN_OUT']}/1.9.0_android.json').writeAsStringSync('${enc.convert(android)}\n');
  });
}
