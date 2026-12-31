import 'dart:async';
import 'providers/shared_link_providers.dart';
import 'ui/shell/shared_collection_import.dart' show handleSharedPage;
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/l10n_for.dart';

import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart'
    show DeviceOrientation, MethodChannel, SystemChrome, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:path/path.dart' as p;
import 'data/settings/json_file_store.dart';
import 'data/settings/key_value_store.dart';

import 'app.dart';
import 'core/app_log.dart';
import 'core/constants.dart' show kEnableYoutube;
import 'core/fire_and_log.dart';
import 'core/global_error_handler.dart';
import 'services/memory/image_cache_cap.dart';
import 'core/native_licenses.dart';
import 'core/paths.dart';
import 'core/startup.dart';
import 'core/permissions.dart' show hasAudioPermission;
import 'core/platform.dart';
import 'core/storage_volumes.dart' show effectiveLocation;
import 'core/theme/wallpaper_theme.dart';
import 'providers/wallpaper_theme_providers.dart';
import 'data/db/app_database.dart';
import 'data/repositories/library_queries.dart';
import 'data/repositories/play_history_repository.dart';
import 'data/repositories/playlist_repository.dart';
import 'data/repositories/offline_repository.dart';
import 'data/repositories/podcast_repository.dart';
import 'data/repositories/radio_repository.dart';
import 'services/radio/radio_browser_client.dart';
import 'data/repositories/track_repository.dart';
import 'data/settings/legacy_id_prefs_import.dart';
import 'data/settings/settings_store.dart';
import 'providers/external_share_actions.dart' show shareCardPainterProvider;
import 'ui/widgets/share_card_maker.dart' show shareCardMaker;
import 'providers/database_providers.dart';
import 'providers/jam_hold.dart' show jamReleasedProvider, jamSettledProvider;
import 'providers/jam_providers.dart' show jamProvider;
import 'providers/task_removal_wiring.dart';
import 'providers/jam_ui_models.dart' show JamRole;
import 'providers/online_providers.dart' show coverFetcherProvider;
import 'providers/startup_providers.dart' show startupSettledProvider;
import 'providers/background_completion_providers.dart' show backgroundCompletionProvider, backgroundWorkProvider;
import 'services/android/first_window.dart';
import 'providers/youtube_providers.dart'
    show createYtDlpService, downloadIndexProvider, ytDlpServiceProvider;
import 'providers/karaoke_video_providers.dart';
import 'providers/library_providers.dart';
import 'providers/open_files_providers.dart' show openFilesProvider;
import 'providers/offline_providers.dart' show offlineRepositoryProvider, pruneOrphanOfflineMarks;
import 'providers/podcast_providers.dart' show episodeInfoStoreProvider, newEpisodeInfoStore, podcastRepositoryProvider;
import 'providers/player_providers.dart';
import 'providers/player_streams.dart' show audioHandlerProvider, playbackPersistenceProvider, playerErrorsProvider;
import 'services/platform/window_title.dart';
import 'services/window/resume_watcher.dart';
import 'services/window/tray_service.dart';
import 'services/window/window_host.dart';
import 'services/window/window_state.dart';
import 'providers/app_restart_provider.dart' show quitAppProvider;
import 'providers/tray_providers.dart';
import 'providers/stream_providers.dart';
import 'providers/vanished_providers.dart';
import 'services/stream/stream_cache.dart';
import 'providers/radio_providers.dart' show radioClientProvider, radioRepositoryProvider;
import 'providers/settings_providers.dart';
import 'providers/share_providers.dart';
import 'services/audio/codecore_audio_handler.dart';
import 'services/audio/crossfade_engine.dart';
import 'services/audio/media_control_labels.dart';
import 'services/audio/just_audio_backend.dart';
import 'services/audio/media_browse_tree.dart';
import 'services/audio/online_entries.dart';
import 'services/audio/radio_interruptions.dart';
import 'services/audio/mpris_controls.dart';
import 'services/audio/smtc_controls.dart';
import 'services/audio/play_queue.dart';
import 'services/audio/playable_finder.dart' show libraryIdsOfBatch;
import 'services/audio/playback_persistence.dart';
import 'services/android/widget_bridge.dart';
import 'services/android/widget_sync.dart';
import 'services/backup/backup_service.dart' show pruneRetiredSettings;
import 'services/backup/device_startup.dart';
import 'services/backup/restore_service.dart';
import 'services/daylist/daylist_store.dart' show DaylistStore, daylistFileName;
import 'services/covers/cover_store.dart';
import 'services/covers/cover_thumbnails.dart';
import 'services/lyrics/romanization_cache.dart' show romanizationCacheFileName;
import 'services/lyrics/translation_cache.dart' show translationCacheFileName;
import 'services/perf/perf_probe.dart';
import 'ui/screens/database_error_app.dart';
import 'ui/screens/now_playing/episode_links.dart';
import 'ui/screens/now_playing/episode_menu.dart';
import 'data/repositories/stream_row_repository.dart';
import 'data/repositories/track_write_repository.dart';
import 'ui/screens/settings/registry/settings_registry.dart';

Future<void> main(List<String> args) async {
  final sinceMain = Stopwatch()..start();
  // Critical → first frame → deferred (F-215); the order is in lib/core/startup.dart.
  final startup = Startup();
  WidgetsFlutterBinding.ensureInitialized();
  installGlobalErrorHandler(); // before anything can throw and before runApp
  AppLog.i('avvio');
  // A phone stays upright however it is turned; desktops are not touched.
  // Not waited for: the manifest already says portrait, and the answer comes
  // slowly while Android is still building the activity (~250 ms on a Mi A3).
  if (Platform.isAndroid) {
    unawaited(
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]),
    );
  }
  registerNativeLicenses();
  LicenseRegistry.addLicense(() async* {
    for (final f in const ['Figtree', 'Unbounded']) {
      yield LicenseEntryWithLineBreaks([
        f,
      ], await rootBundle.loadString('assets/fonts/OFL-$f.txt'));
    }
  });
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['Spleeter pretrained models'],
      'Spleeter pretrained models — MIT License\n'
      'Copyright (c) 2019-present, Deezer SA\n\n'
      'Permission is hereby granted, free of charge, to any person obtaining a copy '
      'of this software and associated documentation files (the "Software"), to deal '
      'in the Software without restriction, including without limitation the rights '
      'to use, copy, modify, merge, publish, distribute, sublicense, and/or sell '
      'copies of the Software, and to permit persons to whom the Software is '
      'furnished to do so, subject to the following conditions:\n\n'
      'The above copyright notice and this permission notice shall be included in all '
      'copies or substantial portions of the Software.\n\n'
      'THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR '
      'IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, '
      'FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE '
      'AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER '
      'LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, '
      'OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE '
      'SOFTWARE.\n\n'
      'The models are used in ONNX format, converted by k2-fsa/sherpa-onnx '
      '(Apache-2.0).',
    );
  });
  if (Platform.isLinux || Platform.isWindows) {
    JustAudioMediaKit.ensureInitialized();
  }

  if (kPerfProbe) PerfProbe.mark('binding', sinceMain);
  // Desktop (F-300): our own settings file behind every SharedPreferences; the player is not built yet.
  var playingNow = () => false;
  if (Platform.isLinux || Platform.isWindows) {
    installDesktopSettingsFile(
      await JsonFileStore.open(Directory(await appSupportDir()), isPlaying: () => playingNow()),
    );
  }
  // A restore chosen in the last run replaces the database before it is opened.
  final prefs = await openSharedPreferences();
  await startup.tolerant('restore', () async => applyPendingRestore(
      dbFile: await databaseFile(),
      staging: await restoreStagingDir(),
      prefs: prefs,
      coversDir: Directory(await coversDir()),
      themeDir: await themeDir(),
      schemaVersion: kSchemaVersion,
      dislikesFile: File(p.join(await appSupportDir(), 'dislikes.json')),
      daylistFile: File(p.join(await appSupportDir(), daylistFileName)),
      romanizationCacheFile: File(
        p.join(await appSupportDir(), romanizationCacheFileName),
      ),
      translationCacheFile: File(
        p.join(await appSupportDir(), translationCacheFileName),
      ),
    ));
  await applyDeviceStartupRules(prefs, Directory(await appSupportDir()));
  await pruneRetiredSettings(prefs); // at every start, restore or not (never throws)
  await flushDesktopSettings(); // the restore and the prune above now only changed memory (also if the database fails next)

  if (kPerfProbe) PerfProbe.mark('pendingRestore', sinceMain);
  final db = AppDatabase.production();
  // Opened (and migrated) here: a database of a newer app, or one that fails, stops the start before anything
  // uses it and shows why instead of a blank window (D-892).
  final dbError = await startup.critical('database', () => databaseErrorScreen(db));
  if (dbError != null) {
    runApp(dbError);
    return;
  }
  // F-316: the pre-restore copy goes after a few good starts (nothing waits for it).
  startup.deferred('countStart', () async => countStartForBeforeRestore(await databaseFile(), staging: await restoreStagingDir()));
  final tracks = TrackRepository(db);
  final streamRows = StreamRowRepository(db);
  final trackWrites = TrackWriteRepository(db);
  final playlists = PlaylistRepository(db);
  final libraryQueries = LibraryQueries(db);
  final history = PlayHistoryRepository(db);
  final episodeInfo = newEpisodeInfoStore();
  final podcasts = PodcastRepository(db, info: episodeInfo);
  final offline = OfflineRepository(db);
  final covers = CoverStore(
    Directory(await coversDir()),
    thumbnails: encodeCoverThumbnail,
  );
  unawaited(
    applyImageCacheCap(PaintingBinding.instance.imageCache, android: Platform.isAndroid),
  );
  final errors = StreamController<PlaybackFailure>.broadcast();
  // The one yt-dlp service of the app: the UI (through the provider) and the
  // player (direct addresses of online entries) share it.
  final ytDlp = createYtDlpService();
  final onlineEntries = OnlineEntries();
  // Shared with the Radio page, so the chosen server is remembered once.
  final radioClient = RadioBrowserClient.standard();
  final radioRepo = RadioRepository(db);
  CodecoreAudioHandler build() => CodecoreAudioHandler(
    CrossfadeEngine(() => JustAudioBackend(withEqualizer: true)),
    PlayQueue(),
    tracks,
    streamRows: streamRows,
    trackWrites: trackWrites,
    onError: errors.add,
    audioPermission: isAndroid ? hasAudioPermission : null,
    online: onlineEntries,
    stopServiceWhenIdle: isAndroid,
    onRadioStart: (station) {
      // The courtesy click for Radio Browser's own stations only.
      if (!station.id.startsWith('manual:')) {
        unawaited(
          radioClient.click(station.id).catchError((Object e, StackTrace st) {
            AppLog.w('radio click failed', e, st);
          }),
        );
      }
      unawaited(
        radioRepo.touchPlayed(station.id).catchError((Object e, StackTrace st) {
          AppLog.w('radio last-played failed', e, st);
        }),
      );
    },
    history: history,
    onEpisodeHeard: (id) => podcasts.markPlayedByTrack(id, true, now: DateTime.now().millisecondsSinceEpoch),
    onEpisodeResumed: (id) => podcasts.markPlayedByTrack(id, false, now: DateTime.now().millisecondsSinceEpoch),
    coverPathFor: (t) =>
        t.coverKey == null ? null : covers.fileFor(t.coverKey!)?.path,
  );

  if (kPerfProbe) PerfProbe.mark('covers', sinceMain);
  // The handler (Android: the service binding, slow) and the settings do not need each other (F-215).
  Future<CodecoreAudioHandler> startHandler() => isAndroid
      ? AudioService.init<CodecoreAudioHandler>(
          builder: build,
          config: const AudioServiceConfig(
            androidNotificationChannelId: 'com.freekmusic.player.audio',
            androidNotificationChannelName: 'Riproduzione',
            androidNotificationOngoing: true,
            androidStopForegroundOnPause: true,
          ),
        )
      : Future.value(build());

  Future<SettingsStore> openSettings() async {
    final store = await SettingsStore.open();
    await store.migrateStorageModeD665();
    await store.migratePlayerBarsD1549();
    // F-306: per-track preferences into the database, before anything reads them (the queries run on drift's isolate).
    await LegacyIdPrefsImport(db, prefs).run(force: db.v29StepRan);
    if (kPerfBuild) await PerfProbe.prepareSettings(store);
    return store;
  }

  final (handler, settingsStore) = await (startHandler(), openSettings()).wait;
  if (kPerfProbe) PerfProbe.mark('audioServiceAndSettings', sinceMain);
  // Linux: the track and the media keys in the desktop (MPRIS). A failure is
  // logged and the app runs without.
  final mpris = Platform.isLinux ? MprisControls() : null;
  if (mpris != null) unawaited(mpris.attach(handler));
  // Windows: the same through SMTC.
  if (Platform.isWindows) unawaited(SmtcControls().attach(handler));

  final persistence = PlaybackPersistence(handler, settingsStore);

  if (kPerfProbe) PerfProbe.mark('settings', sinceMain);
  late final ProviderContainer container; // the tray's «Esci» needs it once the app runs
  // Until the container exists the store answers; then the live state (the store lags 400 ms behind a change).
  final language = LiveLanguage(() => settingsStore.readSettings().language);
  handler.browse = MediaBrowseTree(
    DbBrowseSource(
      tracks,
      libraryQueries,
      playlists,
      radioRepo,
      podcasts,
      offline,
      DaylistStore(() async => File(p.join(await appSupportDir(), daylistFileName))).trackIds,
      streamRows,
    ),
    labels: BrowseLabels.forLanguage(language()),
    coverUri: (k) => covers.fileFor(k)?.uri,
  );
  handler.loadingLabel = () => l10nFor(language()).playerLoading;
  handler.controlLabels = () => MediaControlLabels.forLanguage(language());
  // Home-screen widget and quick tile (Android): fed from here, not from the
  // UI, because the player outlives the activity.
  if (Platform.isAndroid) {
    final bridge = PrefsWidgetBridge(prefs);
    WidgetSync(
      tracks: handler.currentTrackStream,
      playing: handler.playbackState.map((s) => s.playing).distinct(),
      bridge: bridge,
      coverPath: (t) =>
          t.coverKey == null ? null : covers.fileFor(t.coverKey!)?.path,
      initialTrack: handler.currentTrack,
      initialPlaying: handler.playbackState.value.playing,
    );
    // Before runApp, not after the frame: a headless start (media key, widget, tile) never draws one.
    await startup.critical('widgetReady', bridge.markReady);
  }

  if (kPerfProbe) PerfProbe.mark('widget', sinceMain);
  // Independent of each other: asked together (F-215).
  Future<(String, String)> lookupDeviceNames() async {
    if (!Platform.isAndroid) return (Platform.localHostname, '');
    try {
      const ch = MethodChannel('codecore/share');
      final (name, model) = await (ch.invokeMethod<String>('deviceName'), ch.invokeMethod<String>('deviceModel')).wait;
      return (name ?? Platform.localHostname, model ?? '');
    } on Object catch (e) {
      AppLog.d('device name lookup failed', e);
      return (Platform.localHostname, '');
    }
  }

  Future<(StreamCache, String, bool)> openStreamCache() async {
    final wanted = isAndroid ? await effectiveLocation(settingsStore.readSettings().downloadLocation) : '';
    try {
      final r = await StreamCache.openWithFallback(wanted);
      return (r.cache, r.volume, true);
    } on Object catch (e, st) {
      AppLog.e('stream cache could not be opened: streamed tracks will not play', e, st);
      return (await StreamCache.inAppSupport(), '', false);
    }
  }

  // Desktop: the window comes back as it was (F-206), then the tray (D-729): one chain, apart from the rest.
  playingNow = () => handler.playbackState.value.playing;
  Future<TrayService?> startWindowAndTray() async {
    if (!Platform.isLinux && !Platform.isWindows) return null;
    final windowHost = PlatformWindowHost();
    await WindowState(
      host: windowHost,
      read: settingsStore.readWindowBounds,
      write: settingsStore.writeWindowBounds,
      wayland: Platform.isLinux && isWayland(Platform.environment),
    ).start();
    final tray = TrayService(
      host: windowHost,
      adapter: NativeTrayAdapter(),
      labels: trayLabels(language()),
      closeToTray: () => settingsStore.readSettings().closeToTray,
      playPause: () => handler.togglePlayPause(),
      next: () => handler.skipToNext(),
      quit: () => container.read(quitAppProvider)(),
    );
    await tray.start();
    return tray;
  }

  final ((systemName, systemModel), (streamCache, cacheVolume, cacheOpened), trayService) = await (lookupDeviceNames(), openStreamCache(), startWindowAndTray()).wait;
  if (kPerfProbe) PerfProbe.mark('deviceNameAndCache', sinceMain);
  // «Sfondo del PC» (D-1558), Linux only: read before the first frame when in use, so no other theme shows.
  final wallpaperFile = Platform.isLinux ? wallpaperThemeFile(Platform.environment) : null;
  final wallpaper = await readStartupWallpaper(wallpaperFile, settingsStore.readSettings().theme);
  final powerEvents = Platform.isLinux ? LogindPowerEvents() : null;
  container = ProviderContainer(
    overrides: [
      wallpaperThemeFileProvider.overrideWithValue(wallpaperFile),
      if (wallpaper != null) wallpaperThemeInitialProvider.overrideWithValue(wallpaper),
      if (powerEvents != null) wallpaperWakeProvider.overrideWithValue(() => powerEvents.sleeping.where((asleep) => !asleep)),
      episodeLinksProvider.overrideWithValue(episodeLinks),
      sharedLinkOpenerProvider.overrideWithValue((c, r, s) => fireAndLog(handleSharedPage(c, r, s), 'open shared page')),
      trayAvailableProvider.overrideWithValue(trayService?.available ?? false),
      trayServiceProvider.overrideWithValue(trayService),
      systemDeviceNameProvider.overrideWithValue(systemName),
      systemDeviceModelProvider.overrideWithValue(systemModel),
      databaseProvider.overrideWithValue(db),
      // The instances the audio handler already holds, so the graph has one of each.
      trackRepositoryProvider.overrideWithValue(tracks),
      streamRowRepositoryProvider.overrideWithValue(streamRows),
      trackWriteRepositoryProvider.overrideWithValue(trackWrites),
      playlistRepositoryProvider.overrideWithValue(playlists),
      libraryQueriesProvider.overrideWithValue(libraryQueries),
      playHistoryRepositoryProvider.overrideWithValue(history),
      podcastRepositoryProvider.overrideWithValue(podcasts),
      episodeInfoStoreProvider.overrideWithValue(episodeInfo),
      offlineRepositoryProvider.overrideWithValue(offline),
      radioRepositoryProvider.overrideWithValue(radioRepo),
      settingsStoreProvider.overrideWithValue(settingsStore),
      settingsEntriesProvider.overrideWithValue(settingsEntries),
      audioHandlerProvider.overrideWithValue(handler),
      radioClientProvider.overrideWithValue(radioClient),
      ytDlpServiceProvider.overrideWithValue(ytDlp),
      playbackPersistenceProvider.overrideWithValue(persistence),
      jamReleasedProvider.overrideWithValue(handler.taskRemoval.jamOver),
      jamSettledProvider.overrideWithValue(handler.taskRemoval.recheck),
      playerErrorsProvider.overrideWithValue(errors.stream),
      coversDirProvider.overrideWithValue(covers.dir),
      streamCacheProvider.overrideWithValue(streamCache),
      shareCardPainterProvider.overrideWith(shareCardMaker),
    ],
  );
  language.bind(() => container.read(settingsProvider).language);
  if (isAndroid) wireTaskRemoval(container, handler, save: persistence.flush); // the listener lives as long as the app
  if (isAndroid) {
    unawaited(wireRadioInterruptions(handler).catchError((Object e, StackTrace st) => AppLog.w('audio session: radio not held on interruptions', e, st)));
  }
  // A language chosen later shows at once: buttons, loading subtitle, browse folders, tray menu.
  container.listen(settingsProvider.select((s) => s.language), (_, code) {
    handler.languageChanged(code);
    trayService?.relabel(trayLabels(code));
  });
  if (powerEvents != null) {
    ResumeWatcher(
      events: powerEvents,
      isPlaying: () => handler.playbackState.value.playing,
      reopen: handler.reopenCurrent,
      // A Jam guest is driven by the host; an online item needs the network first.
      canReopen: () => handler.canReopen && container.read(jamProvider).role != JamRole.guest,
      needsNetwork: () => handler.currentQueueId?.isOnline ?? false,
      hasNetwork: () => handler.preparer?.hasNetwork() ?? Future.value(true),
    ).start();
  }
  showSettingsNoticeOnce(); // a post-frame callback: shown once the app is up
  void draw() => startup.firstFrame(
    () => runApp(UncontrolledProviderScope(container: container, child: const CodecoreApp())),
  );
  // Started by the charge job: no window, so only the completion runs; the UI (and all it starts) waits for one.
  if (isAndroid && await container.read(backgroundWorkProvider).jobPending()) {
    container.listen(backgroundCompletionProvider, (_, _) {});
    onFirstWindow(draw, playing: handler.playbackState.map((s) => s.playing));
  } else {
    draw();
  }
  fireAndLog(startup.runDeferred(), 'deferred start-up');
  final settingsFile = desktopSettingsFile;
  if (settingsFile != null) {
    WidgetsBinding.instance.addObserver(_FlushSettingsOnLeave());
    // The copy is made only from a start that went well (F-300).
    container.read(startupSettledProvider.future).then((_) => settingsFile.makeBackup()).ignore(); // makeBackup logs its own failures
  }
  // A queued online entry downloaded meanwhile plays its library file (D-81).
  handler.libraryIdOf = container.read(playerControllerProvider).libraryIdOf;
  // The same for a whole queue walk (offline skip): one DB read per chunk.
  handler.libraryIdsOf = (rs) async {
    final index = await container.read(downloadIndexProvider.future);
    return libraryIdsOfBatch(
      rs,
      pathOf: (r) => index.existingPathFor(r.id, source: r.source),
      idsForPaths: container.read(trackRepositoryProvider).idsForPaths,
    );
  };
  mpris?.setShuffle = container.read(playerControllerProvider).setShuffleFromSystem;
  // A saved stream the video of which vanished from YouTube gets its replacement (R-242).
  handler.onStreamGone = (t) => unawaited(container.read(vanishedTracksProvider).handle(t));
  // Plugs the cover download into the saved streams, before the first save (F-1538).
  container.read(coverFetcherProvider);
  // The karaoke video holds the audio's start, so it is plugged in from the beginning (D-647).
  if (kEnableYoutube) container.read(karaokeVideoProvider);
  await pruneOrphanOfflineMarks(container); // the database is open here; never throws
  // The player downloads streamed tracks through the preparer (45.4); before
  // the queue comes back, so a restored streamed track finds it.
  if (cacheOpened) {
    // The cache of the previous volume goes only now: the one in use was opened above.
    await StreamCache.dropLeftBehind(last: settingsStore.streamCacheVolume, current: cacheVolume);
    await settingsStore.writeStreamCacheVolume(cacheVolume);
    container.listen(
      streamPreparerProvider,
      (_, p) => handler.preparer = p,
      fireImmediately: true,
    );
  }
  // The last queue comes back right after the first frame, not before it:
  // preparing the current song in the player is not needed to draw the app.
  unawaited(() async {
    try {
      // A Jam left open keeps the «+» aside: the settings lost it meanwhile (D-342).
      await persistence.restore(
        applyPlus: (on) => container
            .read(settingsProvider.notifier)
            .update((c) => c.copyWith(shufflePlus: on)),
        applyListKey: container.read(playerControllerProvider).restoreListKey,
      );
    } on Object catch (e, st) {
      AppLog.w('restore playback failed', e, st);
    }
    persistence.start();
    // After the restore, or it would replace the file that was just opened.
    if (Platform.isLinux || Platform.isWindows) {
      await container.read(openFilesProvider).start(args);
    }
  }());
  if (Platform.isLinux || Platform.isWindows) {
    final title = WindowTitle();
    void syncTitle() {
      final t = handler.currentTrack;
      final song = t != null && handler.playbackState.value.playing ? songLabel(t.artist, t.title) : null;
      unawaited(title.update(song));
    }

    handler.currentTrackStream.listen((_) => syncTitle());
    handler.playbackState.map((s) => s.playing).distinct().listen((_) => syncTitle());
  }
  if (kPerfProbe) {
    unawaited(PerfProbe.start(db: db, covers: covers, sinceMain: sinceMain));
  }
  // Thumbnails of the covers saved before there were any: after start-up.
  unawaited(
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) async {
      await Future<void>.delayed(const Duration(seconds: 5));
      await covers.fillMissingThumbnails();
      await db.pruneSyncTombstones().then<void>((_) {}, onError: (Object e, StackTrace st) => AppLog.w('tombstone prune failed', e, st));
    }),
  );
}

/// Pause, hide and detach save the pending settings at once (the window may be gone next).
class _FlushSettingsOnLeave with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      flushDesktopSettings().ignore(); // flush logs its own failures
    }
  }
}
