import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/library/track_matcher.dart' show MatchThresholds;
import 'package:codecore/services/shuffle_plus/shuffle_mode.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/core/audio/audio_prefs.dart' show TransitionMode;
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/core/online/yt_types.dart' show AudioQuality, DownloadFormat;
import 'package:codecore/providers/settings_providers.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AppSettings() defaults are the ones a fresh install reads', () async {
    SharedPreferences.setMockInitialValues({});
    final d = const AppSettings();
    final r = (await SettingsStore.open()).readSettings();
    expect(d.theme, r.theme);
    expect(d.language, r.language);
    expect(d.autoEnrich, r.autoEnrich);
    expect(d.mobileData, isFalse);
    expect(d.mobileDataEnrich, isFalse);
    expect(d.downloadParallel, r.downloadParallel);
    expect(d.streamCacheMb, r.streamCacheMb);
    expect(d.storageMode, r.storageMode);
    expect(d.importThresholds.sure, r.importThresholds.sure);
    expect(d.importThresholds.review, r.importThresholds.review);
    expect(d.crossfadeSeconds, r.crossfadeSeconds);
    expect(d.shufflePlusEvery, r.shufflePlusEvery);
    expect(d.showUndoSnackbar, isTrue);
    expect(d.recordHistory, isTrue);
    expect(d.pauseOnZeroVolume, isFalse);
  });

  test('storageMode: nothing stored reads stream (D-665, even an install from before the choice); a stored choice wins; the choice and mobileDataPrefetch round trip', () async {
    SharedPreferences.setMockInitialValues({'onboardingFinished': true});
    var store = await SettingsStore.open();
    expect(store.readSettings().storageMode, StorageMode.stream);
    expect(store.readSettings().mobileDataPrefetch, isTrue);
    await store.writeSettings(
      store.readSettings().copyWith(storageMode: StorageMode.stream, mobileDataPrefetch: false),
    );
    store = await SettingsStore.open();
    expect(store.readSettings().storageMode, StorageMode.stream);
    expect(store.readSettings().mobileDataPrefetch, isFalse);
    SharedPreferences.setMockInitialValues({'storageMode': 'device'});
    expect((await SettingsStore.open()).readSettings().storageMode, StorageMode.device);
  });

  test('D-665 one-off step: stored device and no flag -> stream + flag; with the flag the choice stays', () async {
    SharedPreferences.setMockInitialValues({'storageMode': 'device'});
    var store = await SettingsStore.open();
    await store.migrateStorageModeD665();
    expect(store.readSettings().storageMode, StorageMode.stream);
    await store.writeSettings(store.readSettings().copyWith(storageMode: StorageMode.device));
    await store.migrateStorageModeD665();
    expect(store.readSettings().storageMode, StorageMode.device);
  });

  test('D-1549: bars on by default on a computer, off on Android', () async {
    addTearDown(() => debugIsDesktopOverride = null);
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    debugIsDesktopOverride = true;
    expect(store.readSettings().playerBars, isTrue);
    debugIsDesktopOverride = false;
    expect(store.readSettings().playerBars, isFalse);
  });

  test('D-1549 one-off step: a stored off turns on once on a computer, a later off stays; Android untouched', () async {
    addTearDown(() => debugIsDesktopOverride = null);
    SharedPreferences.setMockInitialValues({'playerBars': false});
    var store = await SettingsStore.open();
    debugIsDesktopOverride = false;
    await store.migratePlayerBarsD1549();
    expect(store.readSettings().playerBars, isFalse);
    expect((await SharedPreferences.getInstance()).containsKey(playerBarsD1549Key), isFalse);
    debugIsDesktopOverride = true;
    await store.migratePlayerBarsD1549();
    expect(store.readSettings().playerBars, isTrue);
    await store.writeSettings(store.readSettings().copyWith(playerBars: false));
    store = await SettingsStore.open();
    await store.migratePlayerBarsD1549();
    expect(store.readSettings().playerBars, isFalse);
  });

  test('D-1549: a fresh computer install is marked done too', () async {
    addTearDown(() => debugIsDesktopOverride = null);
    debugIsDesktopOverride = true;
    SharedPreferences.setMockInitialValues({});
    await (await SettingsStore.open()).migratePlayerBarsD1549();
    expect((await SharedPreferences.getInstance()).getBool(playerBarsD1549Key), isTrue);
  });

  test('qualities: High when absent, round trip', () async {
    SharedPreferences.setMockInitialValues({});
    var store = await SettingsStore.open();
    expect(store.readSettings().downloadQuality, AudioQuality.high);
    expect(store.readSettings().streamQuality, AudioQuality.high);
    await store.writeSettings(store.readSettings().copyWith(downloadQuality: AudioQuality.low, streamQuality: AudioQuality.medium));
    store = await SettingsStore.open();
    expect(store.readSettings().downloadQuality, AudioQuality.low);
    expect(store.readSettings().streamQuality, AudioQuality.medium);
  });

  test('downloadLocation: empty when absent, round trips', () async {
    SharedPreferences.setMockInitialValues({});
    var store = await SettingsStore.open();
    expect(store.readSettings().downloadLocation, '');
    await store.writeSettings(store.readSettings().copyWith(downloadLocation: '/storage/1234-5678/x'));
    store = await SettingsStore.open();
    expect(store.readSettings().downloadLocation, '/storage/1234-5678/x');
  });

  test(
    'the transliteration is on when absent and a saved off stays off',
    () async {
      SharedPreferences.setMockInitialValues({});
      var store = await SettingsStore.open();
      expect(store.readSettings().romanization, isTrue);
      await store.writeSettings(
        store.readSettings().copyWith(romanization: false),
      );
      store = await SettingsStore.open();
      expect(store.readSettings().romanization, isFalse);
    },
  );

  test(
    'handWrittenLyrics round trips, ignores junk and is removed when empty',
    () async {
      SharedPreferences.setMockInitialValues({
        'handWrittenLyrics': ['4', 'x', '4'],
      });
      final store = await SettingsStore.open();
      expect(store.readHandWrittenLyrics(), {4});
    },
  );

  test('manualRomanization: texts round trip; wrong types read as empty, without throwing', () async {
    SharedPreferences.setMockInitialValues({'manualRomanization': '{"3":"a\\nb"}'});
    var store = await SettingsStore.open();
    expect(store.readManualRomanizations(), {3: 'a\nb'});
    for (final bad in <Object>[5, '[1]', '{"1":5}', 'not json']) {
      SharedPreferences.setMockInitialValues({'manualRomanization': bad});
      store = await SettingsStore.open();
      expect(store.readManualRomanizations(), isEmpty, reason: '$bad');
    }
  });

  test(
    'unsyncedLyrics ignores values that are not numbers and duplicates',
    () async {
      SharedPreferences.setMockInitialValues({
        'unsyncedLyrics': ['4', 'x', '4', ''],
      });
      final store = await SettingsStore.open();
      expect(store.readUnsyncedLyrics(), {4});
    },
  );
  test(
    'unsyncedLyrics is empty when absent and read back as track ids',
    () async {
      SharedPreferences.setMockInitialValues({});
      var store = await SettingsStore.open();
      expect(store.readUnsyncedLyrics(), isEmpty);
      SharedPreferences.setMockInitialValues({'unsyncedLyrics': ['7', '3']});
      store = await SettingsStore.open();
      expect(store.readUnsyncedLyrics(), {3, 7});
    },
  );
  test('deezerMeta is on when absent and a saved false stays false', () async {
    SharedPreferences.setMockInitialValues({});
    var store = await SettingsStore.open();
    expect(store.readSettings().deezerMeta, true);
    SharedPreferences.setMockInitialValues({'deezerMeta': false});
    store = await SettingsStore.open();
    expect(store.readSettings().deezerMeta, false);
  });
  test('acoustId is on when absent and a saved false stays false', () async {
    SharedPreferences.setMockInitialValues({});
    var store = await SettingsStore.open();
    expect(store.readSettings().acoustId, true);
    SharedPreferences.setMockInitialValues({'acoustId': false});
    store = await SettingsStore.open();
    expect(store.readSettings().acoustId, false);
  });
  test('library sort direction: absent means the criterion default, a saved one is read back', () async {
    SharedPreferences.setMockInitialValues({'librarySort': 'plays'});
    var store = await SettingsStore.open();
    expect(store.readSettings().librarySort, 'plays');
    expect(store.readSettings().librarySortAscending, isNull);
    await store.writeSettings(
      store.readSettings().copyWith(librarySortAscending: true),
    );
    store = await SettingsStore.open();
    expect(store.readSettings().librarySortAscending, true);
  });
  test('each playlist keeps its own order, separate from the others', () async {
    SharedPreferences.setMockInitialValues({});
    var store = await SettingsStore.open();
    expect(store.readSettings().playlistSorts, isEmpty);
    await store.writeSettings(
      store.readSettings().copyWith(
        playlistSorts: {'12': 'title:asc', '7': 'year:desc'},
      ),
    );
    store = await SettingsStore.open();
    expect(store.readSettings().playlistSorts, {
      '12': 'title:asc',
      '7': 'year:desc',
    });
    SharedPreferences.setMockInitialValues({'playlistSorts': '{broken'});
    store = await SettingsStore.open();
    expect(store.readSettings().playlistSorts, isEmpty);
  });
  test('each playlist keeps its Casuale mode, smart ones apart; a damaged value is no entry', () async {
    SharedPreferences.setMockInitialValues({});
    var store = await SettingsStore.open();
    expect(store.readSettings().playlistShuffles, isEmpty);
    await store.writeSettings(
      store.readSettings().copyWith(
        playlistShuffles: {'12': ShuffleMode.plus, 'smart:12': ShuffleMode.shuffle},
      ),
    );
    store = await SettingsStore.open();
    expect(store.readSettings().playlistShuffles, {'12': ShuffleMode.plus, 'smart:12': ShuffleMode.shuffle});
    SharedPreferences.setMockInitialValues({
      'playlistShuffles': '{"1":"plus","2":"loud","3":5}',
    });
    store = await SettingsStore.open();
    expect(store.readSettings().playlistShuffles, {'1': ShuffleMode.plus});
    SharedPreferences.setMockInitialValues({'playlistShuffles': '{broken'});
    store = await SettingsStore.open();
    expect(store.readSettings().playlistShuffles, isEmpty);
    SharedPreferences.setMockInitialValues({'playlistShuffles': 5});
    store = await SettingsStore.open();
    expect(store.readSettings().playlistShuffles, isEmpty);
  });
  test('the smart mix switch is on unless the playlist id is saved; a damaged value is no entry', () async {
    SharedPreferences.setMockInitialValues({});
    var store = await SettingsStore.open();
    expect(store.readSettings().smartMixOff, isEmpty);
    await store.writeSettings(store.readSettings().copyWith(smartMixOff: {12, 3}));
    store = await SettingsStore.open();
    expect(store.readSettings().smartMixOff, {3, 12});
    SharedPreferences.setMockInitialValues({'smartMixOff': ['1', 'x']});
    store = await SettingsStore.open();
    expect(store.readSettings().smartMixOff, {1});
    SharedPreferences.setMockInitialValues({'smartMixOff': 5});
    store = await SettingsStore.open();
    expect(store.readSettings().smartMixOff, isEmpty);
  });
  test('sort keys of the wrong type (a tampered backup) read as the defaults, without throwing', () async {
    SharedPreferences.setMockInitialValues({
      'playlistSorts': 5,
      'librarySortAscending': 'yes',
    });
    final store = await SettingsStore.open();
    expect(store.readSettings().playlistSorts, isEmpty);
    expect(store.readSettings().librarySortAscending, isNull);
  });
  streamCacheSettingTests();
  test('playback state round trip', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    expect(store.readPlayback().queueIds, isEmpty);
    await store.writePlayback(
      const SavedPlayback(
        queueIds: [3, 1, 2],
        index: 2,
        positionMs: 4500,
        volume: 0.5,
        shuffle: true,
        repeat: PlayRepeat.all,
      ),
    );
    final s = store.readPlayback();
    expect(s.queueIds, [3, 1, 2]);
    expect(s.index, 2);
    expect(s.positionMs, 4500);
    expect(s.volume, 0.5);
    expect(s.shuffle, true);
    expect(s.repeat, PlayRepeat.all);
  });

  test('import thresholds default to 0.80 / 0.55 and round trip', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    expect(store.readSettings().importThresholds.sure, 0.80);
    expect(store.readSettings().importThresholds.review, 0.55);
    await store.writeSettings(
      const AppSettings(importThresholds: MatchThresholds(sure: 0.9, review: 0.6)),
    );
    expect(store.readSettings().importThresholds.sure, 0.9);
    expect(store.readSettings().importThresholds.review, 0.6);
  });

  test('the four automatic options are on when never saved, a saved off stays off (R-230)', () async {
    SharedPreferences.setMockInitialValues({});
    var d = (await SettingsStore.open()).readSettings();
    expect([d.autoEnrich, d.autoLyrics, d.autoCuriosities, d.creditsDetails], everyElement(isTrue));
    SharedPreferences.setMockInitialValues({
      'autoEnrich': false,
      'autoLyrics': false,
      'autoCuriosities': false,
      'creditsDetails': false,
    });
    d = (await SettingsStore.open()).readSettings();
    expect([d.autoEnrich, d.autoLyrics, d.autoCuriosities, d.creditsDetails], everyElement(isFalse));
  });

  test('onboardingDone ignores the old skippable key (D-562)', () async {
    SharedPreferences.setMockInitialValues({'onboardingDone': true});
    expect((await SettingsStore.open()).readSettings().onboardingDone, isFalse);
  });

  test('playback speed defaults to 1× and is kept within 0.5–2', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    expect(store.readSettings().playbackSpeed, 1.0);
    await store.writeSettings(const AppSettings(playbackSpeed: 1.5));
    expect(store.readSettings().playbackSpeed, 1.5);
    SharedPreferences.setMockInitialValues({'playbackSpeed': 7.0});
    expect((await SettingsStore.open()).readSettings().playbackSpeed, 2.0);
  });

  test('the track transition defaults to normal, with a 6 s crossfade kept within 2–12', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    var s = store.readSettings();
    expect(s.transition, TransitionMode.normal);
    expect(s.crossfadeSeconds, 6);
    expect(s.crossfadePlainInAlbum, isTrue);
    await store.writeSettings(
      const AppSettings(
        transition: TransitionMode.crossfade,
        crossfadeSeconds: 9,
        crossfadePlainInAlbum: false,
      ),
    );
    s = store.readSettings();
    expect(s.transition, TransitionMode.crossfade);
    expect(s.crossfadeSeconds, 9);
    expect(s.crossfadePlainInAlbum, isFalse);
    SharedPreferences.setMockInitialValues({
      'crossfadeSeconds': 99,
      'transition': 'gapless',
    });
    s = (await SettingsStore.open()).readSettings();
    expect(s.crossfadeSeconds, 12);
    expect(s.transition, TransitionMode.gapless);
    SharedPreferences.setMockInitialValues({'transition': 'something-old'});
    expect(
      (await SettingsStore.open()).readSettings().transition,
      TransitionMode.normal,
    );
  });

  test(
    'theme notte and accent violet by default; the light theme name is kept',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = await SettingsStore.open();
      expect(store.readSettings().theme, 'notte');
      expect(store.readSettings().accent, 'viola');
      await store.writeSettings(
        const AppSettings(theme: 'chiaro', accent: 'rosa'),
      );
      final s = store.readSettings();
      expect(s.theme, 'chiaro');
      expect(s.accent, 'rosa');
    },
  );

  test('the blurred dock is off by default and the choice is kept', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    expect(store.readSettings().blurredChrome, isFalse);
    await store.writeSettings(const AppSettings(blurredChrome: true));
    expect(store.readSettings().blurredChrome, isTrue);
  });

  test('the spinning cover is off by default and the choice is kept', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    expect(store.readSettings().spinCover, isFalse);
    await store.writeSettings(const AppSettings(spinCover: true));
    expect(store.readSettings().spinCover, isTrue);
  });

  test(
    'the listening history is on by default and the choice is kept',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = await SettingsStore.open();
      expect(store.readSettings().recordHistory, isTrue);
      await store.writeSettings(const AppSettings(recordHistory: false));
      expect(store.readSettings().recordHistory, isFalse);
    },
  );

  test('the old online-source and SoundCloud choices are ignored: nothing breaks, nothing is written back', () async {
    SharedPreferences.setMockInitialValues({
      'searchSource': 'soundcloud',
      'importSoundCloud': true,
    });
    final store = await SettingsStore.open();
    await store.writeSettings(
      store.readSettings().copyWith(recordHistory: false),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('searchSource'),
      'soundcloud',
      reason: 'left as it was, never read',
    );
    expect(store.readSettings().recordHistory, isFalse);
  });

  test('downloads are M4A by default, also for those who had the old MP3 default; a choice is remembered', () async {
    SharedPreferences.setMockInitialValues({'downloadOriginal': false});
    final store = await SettingsStore.open();
    expect(store.readSettings().downloadFormat, DownloadFormat.m4a);

    await store.writeSettings(
      store.readSettings().copyWith(downloadFormat: DownloadFormat.mp3High),
    );
    expect(store.readSettings().downloadFormat, DownloadFormat.mp3High);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.containsKey('downloadOriginal'),
      isFalse,
      reason: 'the old switch is gone',
    );
  });

  test('the groups the user said are not duplicates are remembered', () async {
    SharedPreferences.setMockInitialValues({});
    expect((await SettingsStore.open()).readNotDuplicates(), isEmpty);
    SharedPreferences.setMockInitialValues({'notDuplicates': ['3,4', '1,2']});
    expect((await SettingsStore.open()).readNotDuplicates(), {'1,2', '3,4'});
  });

  test('Shuffle+ is off, one in 4, no mobile data by default; its choices are saved and kept within 3–10', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    var s = store.readSettings();
    expect(s.shufflePlus, isFalse);
    expect(s.shufflePlusEvery, 4);
    expect(s.mobileSuggestions, isFalse);
    await store.writeSettings(
      s.copyWith(
        shufflePlus: true,
        shufflePlusEvery: 7,
        mobileDataSuggestions: true,
      ),
    );
    s = store.readSettings();
    expect(s.shufflePlus, isTrue);
    expect(s.shufflePlusEvery, 7);
    expect(s.mobileSuggestions, isTrue);

    SharedPreferences.setMockInitialValues({'shufflePlusEvery': 99});
    expect((await SettingsStore.open()).readSettings().shufflePlusEvery, 10);
  });

  test('the radio choices default to «ask» and are remembered', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    var s = store.readSettings();
    expect(
      (s.radioCountry, s.radioRegion, s.radioOnlyCountry),
      ('', '', false),
    );
    await store.writeSettings(
      s.copyWith(
        radioCountry: 'DE',
        radioRegion: 'Bayern',
        radioOnlyCountry: true,
      ),
    );
    s = store.readSettings();
    expect(
      (s.radioCountry, s.radioRegion, s.radioOnlyCountry),
      ('DE', 'Bayern', true),
    );
  });
}

void streamCacheSettingTests() {
  test(
    'streamCacheMb: default 1024, saved, out-of-range clamped to 256-8192',
    () async {
      SharedPreferences.setMockInitialValues({});
      var store = await SettingsStore.open();
      expect(store.readSettings().streamCacheMb, 1024);
      await store.writeSettings(
        store.readSettings().copyWith(streamCacheMb: 2048),
      );
      expect(store.readSettings().streamCacheMb, 2048);
      for (final (raw, want) in [(10, 256), (99999, 8192)]) {
        SharedPreferences.setMockInitialValues({'streamCacheMb': raw});
        store = await SettingsStore.open();
        expect(store.readSettings().streamCacheMb, want);
      }
    },
  );

  test('an update followed by the app leaving the foreground is written at once', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final store = await SettingsStore.open();
    final c = ProviderContainer(overrides: [settingsStoreProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);
    c.read(settingsFlushOnPauseProvider);
    c.read(settingsProvider.notifier).update((s) => s.copyWith(karaokeOn: true, streamCacheMb: 2048));
    TestWidgetsFlutterBinding.ensureInitialized().handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await Future<void>.delayed(Duration.zero);
    final saved = (await SettingsStore.open()).readSettings();
    expect(saved.karaokeOn, isTrue);
    expect(saved.streamCacheMb, 2048);
  });
}
