import 'dart:io';

import 'package:codecore/data/settings/pref_keys.dart';
import 'package:codecore/services/backup/restore_service.dart' show kMergeSkippedKeys;
import 'package:codecore/data/sync/settings_sync.dart' show syncedSettingKeys;
import 'package:flutter_test/flutter_test.dart';

import '../support/settings_fixture.dart' show loadPrefsFixture;

// Every preference key `lib/` reads or writes, in exactly one class. The list is frozen: a new key fails the
// test until it is put in ONE of the sets below (decide: does it travel, depend on the device, hold ids...).
// `PrefKeys` is the registry of names (a new constant there must be classified here); the test also scans the
// sources for literals handed to a preferences call outside it (see _scanLib).

/// Travels between my devices in «Sincronizza» (= `syncedSettingKeys`).
const _synced = {
  'theme', 'accent', 'fontScale', 'compactMode', 'reducedMotion', 'spinCover', 'language', 'autoEnrich',
  'autoLyrics', 'deezerMeta', 'creditsDetails', 'romanization', 'autoCuriosities', 'showUndoSnackbar',
  'normalizeVolume', 'librarySort', 'librarySortAscending', 'listSorts', 'downloadFormat', 'downloadQuality',
  'streamQuality', 'importSureThreshold', 'importReviewThreshold', 'playbackSpeed', 'showKaraoke',
  'transition', 'crossfadeSeconds', 'crossfadePlainInAlbum', 'shufflePlusEvery',
};

/// Belongs to this device: never in a backup or a sync (= `kDeviceBoundKeys` and the families of `kDeviceBoundPrefixes`).
const _deviceBound = {
  'deviceId', 'deviceName', 'trustedDevices', 'jamBlocked', 'jamSuspended', 'jamAlways', 'jamFriends', 'jamAnnounceKey', 'discogsToken',
  'enrichBgLast', 'enrichCurioMark', 'enrichMark', 'enrichPaused', 'flatpakNoticeShown', 'moveOfferSeen', 'recogPassAfter', 'recogPassDone', 'genreRereadAfter',
  'genreRereadDone', 'genreStylesOpen', 'storageModeD665', 'playerBarsD1549', 'lastSeenVersion', 'closeToTray', 'windowBounds', 'jamBlePermAsked',
  'lastUpdateCheckDay', 'releasesRetryAt', 'releasesLastNotifiedAt', 'podcastsBackground', 'autoBackup', 'backupFolder', 'backupLastAt',
  'streamCacheVolume', 'libraryGrid', 'libraryGridChosen', 'libraryDensity', 'sidePanel', 'sidebarCollapsed', 'resumeDevices',
  'idPrefsImported', // 189.2: per-track preferences copied into this database (F-306)
  // F-602 (190.1): these joined kDeviceBoundKeys / its prefixes; before, they travelled in a backup
  'downloadLocation', 'receiveFromLan', 'speakerJam.enabled', 'speakerJam.permissionAsked', 'speakerJam.answers',
  'widget.title', 'widget.artist', 'widget.cover', 'widget.playing', 'widget.stamp', 'widget.readyAt',
  'scan_needs_permission', 'radioRefreshedAt',
};

/// Key families (`kDeviceBoundPrefixes`): `savedOnlinePlaylist.<url>`, `importDownloadToo.<id>`, and the keys of
/// `speakerJam.` and `widget.` (listed one by one above too, so each is classified).
const _deviceBoundPrefixes = {'savedOnlinePlaylist.', 'importDownloadToo.'};

/// Holds ids of this database (tracks, playlists): «Unisci» skips it, «Sostituisci» should remove it (F-307).
const _idBound = {
  'playlistSorts', 'playlistShuffles', 'smartMixOff', 'unsyncedLyrics', 'manualRomanization', 'handWrittenLyrics',
  'reviewDismissed', 'reviewChecked', 'notDuplicates', 'jamAside', 'lastQueueIds', 'lastQueueUser', 'lastIndex',
  'lastContextKind', 'lastContextName', 'lastListKey', 'playbackSession',
  'offlinePlaylists', // `s:<id>`; not in kMergeSkippedKeys today (F-1202)
};

/// Not ids, but state of this device's own sessions or timers: «Unisci» skips it (the rest of `kMergeSkippedKeys`).
const _skippedInMerge = {
  'lastPositionMs', 'jamLatencyMs', 'releasesLastRunAt', 'exportifyLastSyncAt',
};

/// Caches, timers, one-shot fix flags and state shared with native code: rewritten by use, meaningless elsewhere.
const _volatile = {
  'deezerGwPausedUntil', 'sharedUnknownCoverFix1', 'mp3DurationFix1',
  'volume', 'shuffle', 'repeat', // saved with the playback session
  'downloadOriginal', // legacy switch: written never, removed by every writeSettings
};

/// User settings that travel in a backup but not in the sync: each device decides (the `stays` of settings_sync_test).
const _backupOnly = {
  'acoustId', 'backgroundEnrich', 'blurredChrome', 'chartCountry', 'checkUpdatesOnStart', 'customThemes',
  'daylistSlots', 'downloadParallel', 'downloadRateLimitKBps', 'eqEnabled',
  'eqGains.headphones', 'eqGains.speaker', 'eqPreset.headphones', 'eqPreset.speaker',
  'iconFollow', 'jamAutoAcceptFriends', 'jamBrokers', 'jamNearbyScan', 'karaokeLevel', 'karaokeOn', 'offlineAuto',
  'offlineBatteryNoticeSeen', 'offlineCapMb', 'offlineLists', 'onboardingFinished', 'pauseOnZeroVolume',
  'playerBars', // default differs between phone and computer (D-1549)
  'podcastChartCountry', 'podcastEpisodeOrder', 'radioCountry', 'radioDataNoticeSeen', 'radioOnlyCountry',
  'radioRegion', 'recentLibrarySearches', 'recentSearches', 'recordHistory', 'releasesNotify', 'releasesTopArtists', 'releasesTopCardSeen',
  'shazamPlaylistUuid', 'shufflePlus', 'storageMode',
  'mobileData', 'mobileData.prefetch', 'mobileData.enrich', 'mobileData.suggestions', 'mobileData.releases', 'mobileData.migrated', // 185.1 (D-863)
  'streamCacheMb', 'suggestContinueHere', 'tagsAlsoInFile', 'writeTagsAfterDownload', 'writeTagsToFiles', 'ytNoticeSeen',
};

/// The keys 185.1 added: not in a 1.9.0 file.
const _mobileData = {'mobileData', 'mobileData.prefetch', 'mobileData.enrich', 'mobileData.suggestions', 'mobileData.releases', 'mobileData.migrated'};

/// Keys that phases 190/191 retire (the playback session moves into one key, F-1300/F-1301; the other four leave the code).
const _retired = {
  'daylistMoodTable', 'shazamAutoDownload', 'exportifyRemindDays', 'exportifySnoozeUntil', 'exportifyOpenedAt',
  'lastQueueIds', 'lastQueueUser', 'lastIndex', 'lastPositionMs', 'volume', 'shuffle', 'repeat',
  'lastContextKind', 'lastContextName', 'lastListKey',
  'prefetchOnMobile', 'enrichOnMetered', 'shufflePlusUnmeteredOnly', 'releasesUnmeteredOnly',
  'manualRomanization', 'handWrittenLyrics', 'unsyncedLyrics', 'reviewDismissed', 'reviewChecked', 'notDuplicates', // 189.4: live in the database
};

/// Removed in phase 182: no code reads them, `kRetiredSettingKeys` prunes them (a 1.9.0 backup still holds them).
const _removed = {
  'daylistMoodTable', 'shazamAutoDownload', 'exportifyRemindDays', 'exportifySnoozeUntil', 'exportifyOpenedAt',
  'prefetchOnMobile', 'enrichOnMetered', 'shufflePlusUnmeteredOnly', 'releasesUnmeteredOnly', // 185.1: migrated into `mobileData.*`
};

const _classes = {
  'synced': _synced,
  'device-bound': _deviceBound,
  'id-bound': _idBound,
  'skipped-in-merge': _skippedInMerge,
  'volatile': _volatile,
  'backup-only': _backupOnly,
  'removed': _removed,
};

final _known = {for (final c in _classes.values) ...c};

bool _isDynamic(String k) => _deviceBoundPrefixes.any(k.startsWith);

/// The families whose members are all listed in `_deviceBound` (the other two are open-ended).
const _listedFamilies = {'speakerJam.', 'widget.'};

/// Literals that look like keys in prefs files but are not preference keys.
const _notPrefKeys = {'VALID_TOKEN_REQUIRED', 'flutter.'}; // deezer_gw_client: `error.containsKey(...)` on a JSON map; `flutter.` is the shared_preferences plugin prefix, not a key

/// The key literals one source file hands to a preferences call, or declares as key constants.
Set<String> _keysIn(String src) {
  final call = RegExp(
    r"\.(?:get|getString|getBool|getInt|getDouble|getStringList|containsKey|setString|setBool|setInt|setDouble|setStringList|remove)\(\s*'([A-Za-z][A-Za-z0-9_.]*)'",
  );
  final decl = RegExp(r"(?:const|static const)\s+(?:String\s+)?(\w+)\s*=\s*'([A-Za-z][A-Za-z0-9_.]*)'");
  // Files that never touch preferences cannot name a key (their `.get('x')` are maps and rows).
  if (!RegExp(r'SharedPreferences|SettingsStore|_prefs|prefs\.').hasMatch(src)) return {};
  return {
    for (final m in call.allMatches(src)) m.group(1)!,
    for (final m in decl.allMatches(src))
      if (RegExp(r'Key$|Prefix$|^flag$').hasMatch(m.group(1)!) || m.group(2)!.startsWith('widget.')) m.group(2)!,
  };
}

/// Every constant of `PrefKeys` (the families, named `...Prefix`, are not keys).
Set<String> _prefKeysConstants() => {
  for (final m in RegExp(r"static const (\w+) = '([A-Za-z][A-Za-z0-9_.]*)'").allMatches(File('lib/data/settings/pref_keys.dart').readAsStringSync()))
    if (!m.group(1)!.endsWith('Prefix')) m.group(2)!,
};

/// Every key of `PrefKeys` and every key literal in `lib/`.
Set<String> _scanLib() => {
  ..._prefKeysConstants(),
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
    ..._keysIn(f.readAsStringSync()),
}.difference(_notPrefKeys);

String _allLib() => [
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
    f.readAsStringSync(),
].join('\n');

void main() {
  test('every key is in exactly one class', () {
    final seen = <String, String>{};
    for (final c in _classes.entries) {
      for (final k in c.value) {
        expect(seen[k], isNull, reason: '$k is in both ${seen[k]} and ${c.key}');
        seen[k] = c.key;
      }
    }
    for (final p in _deviceBoundPrefixes) {
      expect(_known.where((k) => k.startsWith(p)), isEmpty, reason: 'the family $p is a prefix, not a list');
    }
  });

  test('the scanner sees a new key in a call and in a constant (so the test below can fail)', () {
    expect(_keysIn("import 'x/shared_preferences.dart'; void f(SharedPreferences p) => p.setBool('brandNewKey', true);"), {'brandNewKey'});
    expect(_keysIn("class A { final SharedPreferences p; static const _newFlagKey = 'newFlag'; }"), {'newFlag'});
    expect(_keysIn("final m = {}; m.remove('notPrefs');"), isEmpty);
  });

  test('the class sizes are frozen', () {
    expect({for (final c in _classes.entries) c.key: c.value.length}, {
      'synced': 29,
      'device-bound': 54,
      'id-bound': 18,
      'skipped-in-merge': 4,
      'volatile': 7,
      'backup-only': 54,
      'removed': 9,
    });
    expect(_known.length, 175);
  });

  test('a key read or written anywhere in lib/ that is not classified fails here', () {
    final unclassified = _scanLib().where((k) => !_known.contains(k) && !_isDynamic(k)).toList()..sort();
    expect(unclassified, isEmpty, reason: 'new preference key: add it to exactly one class of this file');
  });

  test('no classified key is stale: each one is still a literal in lib/ (families and eq keys are built)', () {
    final lib = _allLib();
    const built = {'eqPreset.speaker', 'eqGains.speaker', 'eqPreset.headphones', 'eqGains.headphones'};
    final gone = [
      for (final k in _known)
        if (!built.contains(k) && !lib.contains("'$k'")) k,
    ];
    expect(gone, isEmpty);
  });

  test('the registries agree with the classes', () {
    expect(syncedSettingKeys, _synced);
    expect(kSyncedKeys, _synced);
    expect(kDeviceBoundKeys.difference(_deviceBound), isEmpty);
    expect(kDeviceBoundPrefixes.toSet(), {..._deviceBoundPrefixes, ..._listedFamilies});
    expect(kMergeSkippedKeys, {..._idBound, ..._skippedInMerge}.difference({'offlinePlaylists'}));
    expect(kIdKeyedKeys.toSet(), {'manualRomanization', 'handWrittenLyrics', 'unsyncedLyrics', 'reviewDismissed', 'reviewChecked', 'notDuplicates'});
  });

  // F-602 (190.1, was a CHAR-DEFECT): a key is device-bound exactly when it is in the class, so a backup or a sync
  // never carries `downloadLocation`, `receiveFromLan`, `speakerJam.*`, `widget.*`, `scan_needs_permission`, `radioRefreshedAt`.
  test('F-602: isDeviceBound is true for every device-bound key and for no other classified key', () {
    expect(_deviceBound.where((k) => !isDeviceBound(k)), isEmpty);
    expect(_known.difference(_deviceBound).where(isDeviceBound), isEmpty);
    expect(isDeviceBound('importDownloadToo.7'), isTrue);
    expect(isDeviceBound('savedOnlinePlaylist.https://x'), isTrue);
    expect(isDeviceBound('widget.somethingNew'), isTrue, reason: 'a family is a prefix check');
    expect(isDeviceBound('theme'), isFalse);
  });

  test('kRetiredSettingKeys never holds a live key (every one is in _retired)', () {
    final live = {..._synced, ..._deviceBound, ..._backupOnly}.difference(_retired);
    expect(kRetiredSettingKeys.intersection(live), isEmpty);
    expect(_retired.containsAll(kRetiredSettingKeys), isTrue);
    // The six per-track keys stay classed id-bound (the merge skips them); since 189.4 they are retired too.
    expect(kRetiredSettingKeys, {..._removed, ...kIdKeyedKeys});
  });

  test('the retiring keys are all classified, and the 1.9.0 fixture holds every classified key', () {
    expect(_known.containsAll(_retired), isTrue);
    final fixture = loadPrefsFixture().keys.toSet();
    final dynamicInFixture = fixture.where(_isDynamic).toSet();
    expect(dynamicInFixture.length, 2);
    // `downloadOriginal` is only ever removed, so a written fixture cannot hold it.
    // The 1.9.0 file predates the new `mobileData.*` keys (the old four are in it), `podcastsBackground` (F-609), `idPrefsImported` (F-306) `jamAlways` (252) `listSorts` (261) and `podcastChartCountry` (266) `discogsToken` (273.6, the file of the local secrets) `genreStylesOpen` (273.4) `sidebarCollapsed` (D-1516).
    expect(fixture.difference(dynamicInFixture), _known.difference({'downloadOriginal', ..._mobileData, 'recentLibrarySearches', 'podcastsBackground', 'idPrefsImported', 'playbackSession', 'playerBars', 'playerBarsD1549', 'jamAlways', 'listSorts', 'podcastChartCountry', 'discogsToken', 'genreStylesOpen', 'sidebarCollapsed', 'enrichCurioMark', 'enrichBgLast', 'backgroundEnrich', 'enrichPaused'}));
  });
}
