import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_log.dart';
import '../../core/constants.dart' show kEnableYoutube;
import '../../services/audio/audio_backend.dart' show TransitionMode;
import '../../services/audio/equalizer.dart';
import '../../services/audio/play_queue.dart';
import '../../services/daylist/daylist_slots.dart';
import '../../services/daylist/mood_table.dart';
import '../../core/match_thresholds.dart';
import '../../services/online/youtube_service.dart' show AudioQuality, DownloadFormat;
import '../../services/recognition/track_identity.dart' show kRecogVersion;
import '../../core/shuffle_mode.dart';
import 'key_value_store.dart';
import 'pref_keys.dart';

export 'mobile_data_migration.dart';


/// The equalizer curve chosen for one kind of output (speaker or headphones).
class EqProfile {
  const EqProfile({this.preset = EqPreset.flat, this.custom = const []});

  final EqPreset preset;

  /// The user's own gains in dB, one per band (used when [preset] is custom).
  final List<double> custom;

  EqProfile copyWith({EqPreset? preset, List<double>? custom}) =>
      EqProfile(preset: preset ?? this.preset, custom: custom ?? this.custom);
}

/// Whether the launcher icon (Android) follows the theme: not decided yet
/// (the user is asked at the first change), yes, or no.
enum IconFollow { ask, on, off }

/// Where the user keeps the music: files on the device, or saved tracks played
/// from the net (D-575).
enum StorageMode { device, stream }

/// The lists «Offline automatico» keeps ready (D-790); the names are the strings saved in `offlineLists`.
enum OfflineList { favorites, daylist, recent }

/// Episode order of a podcast (D-788); the names are the strings saved in `podcastEpisodeOrder`.
enum EpisodeOrder { newest, oldest }

/// D-665: streaming first for everyone (also an install from before the choice, when nothing was stored);
/// the `lite` build has no yt-dlp, so it stays on the device. A stored choice always wins.
const kDefaultStorageMode = kEnableYoutube ? StorageMode.stream : StorageMode.device;

class AppSettings {
  const AppSettings({
    this.theme = 'notte',
    this.accent = 'viola',
    this.fontScale = 1.0,
    this.compactMode = false,
    this.reducedMotion = false,
    this.spinCover = false,
    this.pauseOnZeroVolume = false,
    this.blurredChrome = false,
    this.closeToTray = false,
    this.language = 'it',
    this.autoEnrich = true,
    this.autoLyrics = true,
    this.deezerMeta = true,
    this.acoustId = true,
    this.creditsDetails = true,
    this.romanization = true,
    this.autoCuriosities = true,
    this.showUndoSnackbar = true,
    this.deviceName,
    this.jamLatencyMs = 0,
    this.normalizeVolume = false,
    this.receiveFromLan = false,
    this.librarySort = 'recent',
    this.librarySortAscending,
    this.playlistSorts = const {},
    this.podcastEpisodeOrder = const {},
    this.playlistShuffles = const {},
    this.smartMixOff = const {},
    this.libraryGrid,
    this.libraryDensity = 1,
    this.recentSearches = const [],
    this.ytNoticeSeen = false,
    this.onboardingDone = false,
    this.recordHistory = true,
    this.suggestContinueHere = true,
    this.downloadParallel = 2,
    this.downloadRateLimitKBps = 0,
    this.downloadFormat = DownloadFormat.m4a,
    this.downloadQuality = AudioQuality.high,
    this.streamQuality = AudioQuality.high,
    this.streamCacheMb = 1024,
    this.offlineAuto = false,
    this.offlineLists = const [OfflineList.favorites, OfflineList.daylist, OfflineList.recent],
    this.offlineCapMb = 2048,
    this.offlinePlaylists = const [],
    this.resumeDevices = const [],
    this.offlineBatteryNoticeSeen = false,
    this.downloadLocation = '',
    this.autoBackup = false,
    this.backupFolder = '',
    this.storageMode = kDefaultStorageMode,
    this.mobileData = false,
    this.mobileDataPrefetch = true,
    this.mobileDataEnrich = false,
    this.mobileDataSuggestions = false,
    this.mobileDataReleases = true,
    this.importThresholds = const MatchThresholds(),
    this.playbackSpeed = 1.0,
    this.eqEnabled = false,
    this.karaokeOn = false,
    this.showKaraoke = true,
    this.karaokeLevel = 0.2,
    this.eqSpeaker = const EqProfile(),
    this.eqHeadphones = const EqProfile(),
    this.transition = TransitionMode.normal,
    this.crossfadeSeconds = 6,
    this.crossfadePlainInAlbum = true,
    this.writeTagsToFiles = false,
    this.tagsAlsoInFile = true,
    this.writeTagsAfterDownload = true,
    this.shufflePlus = false,
    this.shufflePlusEvery = 4,
    this.radioCountry = '',
    this.radioRegion = '',
    this.chartCountry = '',
    this.radioOnlyCountry = false,
    this.iconFollow = IconFollow.ask,
  });

  final String theme;

  /// The first-run guide was finished (stored as `onboardingFinished`: users who skipped it under the old key see it once more, D-562).
  final bool onboardingDone;

  /// Keep the listening history (`plays`); local only.
  final bool recordHistory;

  /// Offer «Continua qui da NOME» when another device of mine plays (D-807); local only.
  final bool suggestContinueHere;

  /// One of the eight accent names (`CcAccent`); unknown ones mean violet.
  final String accent;
  final double fontScale;

  /// The now-playing cover turns while music plays; off by default.
  final bool spinCover;

  /// Volume at zero pauses local playback, raising it resumes (off).
  final bool pauseOnZeroVolume;

  /// Dock and headers semi-transparent with a blur; off by default (slow on weak phones, D-406).
  final bool blurredChrome;

  /// Desktop: the window's X hides it into the system tray instead of quitting (D-729). Device-bound.
  final bool closeToTray;
  final bool compactMode,
      reducedMotion,
      autoEnrich,
      autoLyrics,
      showUndoSnackbar;

  /// Deezer as a metadata source (data only); on unless the user turned it off.
  final bool deezerMeta, acoustId, creditsDetails, autoCuriosities;

  /// Transliteration under CJK lyrics (D-459, D-475): on unless the user turned it off.
  final bool romanization;

  /// Applies ReplayGain (track gain) at playback time.
  final bool normalizeVolume;

  /// Listen for offers from nearby devices while the app is open.
  final bool receiveFromLan;
  final String language;

  /// Library order: the name of a `LibrarySort`.
  final String librarySort;

  /// Direction of [librarySort]; null = the criterion's own (latest/most first).
  final bool? librarySortAscending;

  /// Each playlist's own order, by playlist id: «criterion:asc|desc» (D-424).
  /// A missing id means the personal order.
  final Map<String, String> playlistSorts;

  /// Episode order of each podcast by feed address; missing = newest (D-788).
  final Map<String, EpisodeOrder> podcastEpisodeOrder;

  /// The «Casuale» mode of each playlist: key `'<id>'`, or `'smart:<id>'` for a smart one; missing = off.
  final Map<String, ShuffleMode> playlistShuffles;

  /// Ids of the smart playlists whose «brani simili che non hai» mix is off (D-757); on by default.
  final Set<int> smartMixOff;

  /// Library as a grid (true) or a list (false); null = never chosen, the
  /// screen picks by width. Stays on this device, out of backups (D-739).
  final bool? libraryGrid;

  /// Grid density: 0 small, 1 medium, 2 large. Stays on this device (D-739).
  final int libraryDensity;

  /// Latest library searches, newest first (max 10).
  final List<String> recentSearches;

  /// The YouTube legal notice was dismissed once.
  final bool ytNoticeSeen;

  /// Downloads running at once (1–3).
  final int downloadParallel;

  /// Download speed cap in KB/s; 0 = none.
  final int downloadRateLimitKBps;

  /// M4A keeps YouTube's AAC as served; MP3 converts for players that need it.
  final DownloadFormat downloadFormat;
  final AudioQuality downloadQuality;
  final AudioQuality streamQuality;

  /// Disk space for the streaming cache, in MB (256–8192).
  final int streamCacheMb;

  /// Offline automatico (D-790): on/off, the active lists (`favorites`, `daylist`, `recent`), the space cap,
  /// the playlists marked Offline (`p:<uuid>` / `s:<smart id>`, never synced) and the one-time battery notice.
  final bool offlineAuto, offlineBatteryNoticeSeen;
  final List<OfflineList> offlineLists;
  final List<String> offlinePlaylists;

  /// Bluetooth addresses that resume the queue when they connect (Android; device-bound).
  final List<String> resumeDevices;
  final int offlineCapMb;

  /// D-579: Android = app folder of the SD volume, desktop = chosen download folder; empty = default.
  final String downloadLocation;

  /// R-241: weekly backup into [backupFolder] (off by default).
  final bool autoBackup;
  final String backupFolder;

  /// Where the music lives; the onboarding sets it, older installs keep `device` (D-598).
  final StorageMode storageMode;

  /// Mobile data (D-863, D-888): [mobileData] lets every network job use it; with it off, only the jobs whose
  /// exception is on do. Defaults keep what the four old switches did: pre-load (D-577) and new releases on,
  /// enrichment (D-683) and suggestions (Shuffle+, Daylist) off.
  final bool mobileData, mobileDataPrefetch, mobileDataEnrich, mobileDataSuggestions, mobileDataReleases;

  bool get mobilePrefetch => mobileData || mobileDataPrefetch;
  bool get mobileEnrich => mobileData || mobileDataEnrich;
  bool get mobileSuggestions => mobileData || mobileDataSuggestions;
  bool get mobileReleases => mobileData || mobileDataReleases;

  /// CSV import: score from which a match is downloaded without asking, and
  /// from which it is at least proposed (advanced settings). Clamped by [_normalized].
  final MatchThresholds importThresholds;

  /// Playback speed (0.5–2.0), the same for every track; tone is preserved.
  final double playbackSpeed;

  /// Equalizer on/off (Android) and its curve for each kind of output.
  final bool eqEnabled;

  /// Karaoke: stays on across tracks; the level is the AI «Voce» slider, 0 (voice lowest) to 1 (original).
  final bool karaokeOn;

  /// «Mostra il karaoke» (D-627): off hides the microphone and switches karaoke off.
  final bool showKaraoke;
  final double karaokeLevel;

  final EqProfile eqSpeaker, eqHeadphones;

  /// How one track gives way to the next, and the length of a crossfade.
  final TransitionMode transition;
  final int crossfadeSeconds;

  /// Inside an album the tracks follow each other plainly, with no fade.
  final bool crossfadePlainInAlbum;

  /// Shuffle+ (phase 31): with shuffle on, a song you do not have every
  /// [shufflePlusEvery] songs (3–10); [mobileSuggestions] says whether it may use mobile data.
  final bool shufflePlus;
  final int shufflePlusEvery;

  /// Radio (phase 33): the country (ISO code; empty = the system's) and the
  /// region id chosen for «Vicino a te» (empty = still to ask); search only
  /// inside the country.
  final String radioCountry, radioRegion;

  /// Country of the Top 20 charts (ISO code); empty = follow the device locale.
  final String chartCountry;
  final bool radioOnlyCountry;

  /// The launcher icon follows the theme and accent (Android).
  final IconFollow iconFollow;

  /// Edits of title, artist, album… are also written into the music files
  /// (through `SafeTagWriter`, with a backup). Off by default.
  final bool writeTagsToFiles;

  /// With [writeTagsToFiles] on: the last answer to «also in the file?».
  final bool tagsAlsoInFile;

  /// Tags of files Codecore downloaded or received are written into them.
  final bool writeTagsAfterDownload;

  /// Shown to the device on the other side of a LAN share; null = hostname.
  final String? deviceName;

  /// Extra output latency of this device in a synchronised Jam (ms).
  final int jamLatencyMs;

  AppSettings copyWith({
    String? theme,
    String? accent,
    double? fontScale,
    bool? compactMode,
    bool? reducedMotion,
    bool? spinCover,
    bool? pauseOnZeroVolume,
    bool? blurredChrome,
    bool? closeToTray,
    String? language,
    bool? autoEnrich,
    bool? autoLyrics,
    bool? deezerMeta,
    bool? acoustId,
    bool? creditsDetails,
    bool? romanization,
    bool? autoCuriosities,
    bool? showUndoSnackbar,
    String? deviceName,
    int? jamLatencyMs,
    bool? normalizeVolume,
    bool? receiveFromLan,
    String? librarySort,
    bool? librarySortAscending,
    Map<String, String>? playlistSorts,
    Map<String, EpisodeOrder>? podcastEpisodeOrder,
    Map<String, ShuffleMode>? playlistShuffles,
    Set<int>? smartMixOff,
    bool? libraryGrid,
    int? libraryDensity,
    List<String>? recentSearches,
    bool? ytNoticeSeen,
    bool? onboardingDone,
    bool? recordHistory,
    bool? suggestContinueHere,
    int? downloadParallel,
    int? downloadRateLimitKBps,
    DownloadFormat? downloadFormat,
    AudioQuality? downloadQuality,
    AudioQuality? streamQuality,
    int? streamCacheMb,
    bool? offlineAuto,
    List<OfflineList>? offlineLists,
    int? offlineCapMb,
    List<String>? offlinePlaylists,
    List<String>? resumeDevices,
    bool? offlineBatteryNoticeSeen,
    String? downloadLocation,
    bool? autoBackup,
    String? backupFolder,
    StorageMode? storageMode,
    bool? mobileData,
    bool? mobileDataPrefetch,
    bool? mobileDataEnrich,
    bool? mobileDataSuggestions,
    bool? mobileDataReleases,
    MatchThresholds? importThresholds,
    double? playbackSpeed,
    bool? eqEnabled,
    bool? karaokeOn,
    bool? showKaraoke,
    double? karaokeLevel,
    EqProfile? eqSpeaker,
    EqProfile? eqHeadphones,
    TransitionMode? transition,
    int? crossfadeSeconds,
    bool? crossfadePlainInAlbum,
    bool? writeTagsToFiles,
    bool? tagsAlsoInFile,
    bool? writeTagsAfterDownload,
    bool? shufflePlus,
    int? shufflePlusEvery,
    String? radioCountry,
    String? radioRegion,
    String? chartCountry,
    bool? radioOnlyCountry,
    IconFollow? iconFollow,
    // `x ?? this.x` cannot go back to null: these flags do (F-1204).
    bool clearDeviceName = false,
    bool clearLibrarySortAscending = false,
    bool clearLibraryGrid = false,
  }) => AppSettings(
    theme: theme ?? this.theme,
    accent: accent ?? this.accent,
    fontScale: fontScale ?? this.fontScale,
    compactMode: compactMode ?? this.compactMode,
    reducedMotion: reducedMotion ?? this.reducedMotion,
    spinCover: spinCover ?? this.spinCover,
    pauseOnZeroVolume: pauseOnZeroVolume ?? this.pauseOnZeroVolume,
    blurredChrome: blurredChrome ?? this.blurredChrome,
    closeToTray: closeToTray ?? this.closeToTray,
    language: language ?? this.language,
    autoEnrich: autoEnrich ?? this.autoEnrich,
    autoLyrics: autoLyrics ?? this.autoLyrics,
    deezerMeta: deezerMeta ?? this.deezerMeta,
    acoustId: acoustId ?? this.acoustId,
    creditsDetails: creditsDetails ?? this.creditsDetails,
    romanization: romanization ?? this.romanization,
    autoCuriosities: autoCuriosities ?? this.autoCuriosities,
    showUndoSnackbar: showUndoSnackbar ?? this.showUndoSnackbar,
    deviceName: clearDeviceName ? null : deviceName ?? this.deviceName,
    jamLatencyMs: jamLatencyMs ?? this.jamLatencyMs,
    normalizeVolume: normalizeVolume ?? this.normalizeVolume,
    receiveFromLan: receiveFromLan ?? this.receiveFromLan,
    librarySort: librarySort ?? this.librarySort,
    librarySortAscending: clearLibrarySortAscending ? null : librarySortAscending ?? this.librarySortAscending,
    playlistSorts: playlistSorts ?? this.playlistSorts,
    podcastEpisodeOrder: podcastEpisodeOrder ?? this.podcastEpisodeOrder,
    playlistShuffles: playlistShuffles ?? this.playlistShuffles,
    smartMixOff: smartMixOff ?? this.smartMixOff,
    libraryGrid: clearLibraryGrid ? null : libraryGrid ?? this.libraryGrid,
    libraryDensity: libraryDensity ?? this.libraryDensity,
    recentSearches: recentSearches ?? this.recentSearches,
    ytNoticeSeen: ytNoticeSeen ?? this.ytNoticeSeen,
    onboardingDone: onboardingDone ?? this.onboardingDone,
    recordHistory: recordHistory ?? this.recordHistory,
    suggestContinueHere: suggestContinueHere ?? this.suggestContinueHere,
    downloadParallel: downloadParallel ?? this.downloadParallel,
    downloadRateLimitKBps: downloadRateLimitKBps ?? this.downloadRateLimitKBps,
    downloadFormat: downloadFormat ?? this.downloadFormat,
    downloadQuality: downloadQuality ?? this.downloadQuality,
    streamQuality: streamQuality ?? this.streamQuality,
    streamCacheMb: streamCacheMb ?? this.streamCacheMb,
    offlineAuto: offlineAuto ?? this.offlineAuto,
    offlineLists: offlineLists ?? this.offlineLists,
    offlineCapMb: offlineCapMb ?? this.offlineCapMb,
    offlinePlaylists: offlinePlaylists ?? this.offlinePlaylists,
    resumeDevices: resumeDevices ?? this.resumeDevices,
    offlineBatteryNoticeSeen: offlineBatteryNoticeSeen ?? this.offlineBatteryNoticeSeen,
    downloadLocation: downloadLocation ?? this.downloadLocation,
    autoBackup: autoBackup ?? this.autoBackup,
    backupFolder: backupFolder ?? this.backupFolder,
    storageMode: storageMode ?? this.storageMode,
    mobileData: mobileData ?? this.mobileData,
    mobileDataPrefetch: mobileDataPrefetch ?? this.mobileDataPrefetch,
    mobileDataEnrich: mobileDataEnrich ?? this.mobileDataEnrich,
    mobileDataSuggestions: mobileDataSuggestions ?? this.mobileDataSuggestions,
    mobileDataReleases: mobileDataReleases ?? this.mobileDataReleases,
    importThresholds: importThresholds ?? this.importThresholds,
    playbackSpeed: playbackSpeed ?? this.playbackSpeed,
    eqEnabled: eqEnabled ?? this.eqEnabled,
    karaokeOn: karaokeOn ?? this.karaokeOn,
    showKaraoke: showKaraoke ?? this.showKaraoke,
    karaokeLevel: karaokeLevel ?? this.karaokeLevel,
    eqSpeaker: eqSpeaker ?? this.eqSpeaker,
    eqHeadphones: eqHeadphones ?? this.eqHeadphones,
    transition: transition ?? this.transition,
    crossfadeSeconds: crossfadeSeconds ?? this.crossfadeSeconds,
    crossfadePlainInAlbum: crossfadePlainInAlbum ?? this.crossfadePlainInAlbum,
    writeTagsToFiles: writeTagsToFiles ?? this.writeTagsToFiles,
    tagsAlsoInFile: tagsAlsoInFile ?? this.tagsAlsoInFile,
    writeTagsAfterDownload:
        writeTagsAfterDownload ?? this.writeTagsAfterDownload,
    shufflePlus: shufflePlus ?? this.shufflePlus,
    shufflePlusEvery: shufflePlusEvery ?? this.shufflePlusEvery,
    radioCountry: radioCountry ?? this.radioCountry,
    radioRegion: radioRegion ?? this.radioRegion,
    chartCountry: chartCountry ?? this.chartCountry,
    radioOnlyCountry: radioOnlyCountry ?? this.radioOnlyCountry,
    iconFollow: iconFollow ?? this.iconFollow,
  )._normalized();

  /// The invariants of the values, for [SettingsStore.readSettings] and [copyWith]: a value out of range is
  /// brought inside, so what a session uses is what a restart reads back (F-1205).
  AppSettings _normalized() {
    final t = importThresholds.clamped();
    final density = libraryDensity.clamp(0, 2),
        parallel = downloadParallel.clamp(1, 3),
        cache = streamCacheMb.clamp(256, 8192),
        cap = offlineCapMb.clamp(256, 32768),
        speed = playbackSpeed.clamp(0.5, 2.0).toDouble(),
        level = karaokeLevel.clamp(0.0, 1.0).toDouble(),
        fade = crossfadeSeconds.clamp(2, 12),
        every = shufflePlusEvery.clamp(3, 10);
    // compareTo, not ==: a NaN must count as unchanged, or this would never stop.
    bool same(double a, double b) => a.compareTo(b) == 0;
    if (same(t.sure, importThresholds.sure) && same(t.review, importThresholds.review) && same(speed, playbackSpeed) &&
        same(level, karaokeLevel) && density == libraryDensity && parallel == downloadParallel && cache == streamCacheMb &&
        cap == offlineCapMb && fade == crossfadeSeconds && every == shufflePlusEvery) {
      return this;
    }
    return copyWith(importThresholds: t, libraryDensity: density, downloadParallel: parallel, streamCacheMb: cache,
        offlineCapMb: cap, playbackSpeed: speed, karaokeLevel: level, crossfadeSeconds: fade, shufflePlusEvery: every);
  }
}

class SavedPlayback {
  const SavedPlayback({
    this.queueIds = const [],
    this.index = 0,
    this.positionMs = 0,
    this.volume = 1.0,
    this.shuffle = false,
    this.repeat = PlayRepeat.off,
    this.contextKind,
    this.contextName,
    this.listKey,
    this.userAhead = 0,
  });

  final List<int> queueIds;
  final int index, positionMs;

  /// Where the queue came from (`PlayContextKind.index` and the list's name);
  /// null in what older versions saved.
  final int? contextKind;
  final String? contextName;

  /// The key of the list that started the queue, kept only for the Home's
  /// «Casuale su tutto» (its lock outlives a restart, D-767).
  final String? listKey;

  /// Entries of the user block after the current one (absent in older saves = 0).
  final int userAhead;
  final double volume;
  final bool shuffle;
  final PlayRepeat repeat;
}

const enrichMarkKey = PrefKeys.enrichMark;

/// Tracks whose synced lyrics are switched off (track ids, D-472).
const unsyncedLyricsKey = PrefKeys.unsyncedLyrics;

/// Tracks whose lyrics the user typed in the editor (track ids, D-475).
const handWrittenLyricsKey = PrefKeys.handWrittenLyrics;

/// Transliterations typed by hand, as JSON `{"trackId": "text"}` (D-475).
const manualRomanizationKey = PrefKeys.manualRomanization;

/// Daylist slots and the user's changes to the genre -> mood table. Not
/// device-bound: they travel in the backup's settings.json.
const daylistSlotsKey = PrefKeys.daylistSlots;
const moodTableKey = PrefKeys.daylistMoodTable;
const recogPassAfterKey = PrefKeys.recogPassAfter;
const recogPassDoneKey = PrefKeys.recogPassDone;
const genreRereadAfterKey = PrefKeys.genreRereadAfter, genreRereadDoneKey = PrefKeys.genreRereadDone;

/// D-665 one-off step done on this device (device-bound: a restored backup neither repeats nor blocks it).
const storageModeD665Key = PrefKeys.storageModeD665;

/// «Chiudi nella barra di sistema» (D-729). Device-bound: a restore must not hide the window of a PC without a tray.
const closeToTrayKey = PrefKeys.closeToTray;

/// On by default on Windows, off on Linux (GNOME shows the tray only with the AppIndicator extension).
bool closeToTrayDefault({bool? windows}) => windows ?? Platform.isWindows;

/// Last window position and size, `x,y,w,h`. Device-bound: it only makes sense on this screen (D-739).
const windowBoundsKey = PrefKeys.windowBounds;

/// Last version whose «Aggiornata alla X» page was decided on. Device-bound: a restore must not show the page nor hide it.
const lastSeenVersionKey = PrefKeys.lastSeenVersion;

/// F-214: the flatpak data-folder notice was shown. Device-bound: a restore must not repeat or hide it.
const flatpakNoticeShownKey = PrefKeys.flatpakNoticeShown;

/// «Vieni da un altro dispositivo?» was shown or skipped on this device (device-bound, R-367).
const moveOfferSeenKey = PrefKeys.moveOfferSeen;

/// `savedOnlinePlaylist.<sourceUrl>` → uuid of the library playlist an online page was saved as (its heart).
/// Device-bound: outside the backup, and checked against the playlists before use.
const savedOnlinePlaylistPrefix = PrefKeys.savedOnlinePlaylistPrefix;

class SettingsStore {
  SettingsStore(SharedPreferences prefs) : _prefs = SharedPreferencesStore(prefs);
  SettingsStore.withStore(this._prefs);

  String? readSavedOnlinePlaylist(String sourceUrl) => _prefs.getString('$savedOnlinePlaylistPrefix$sourceUrl');

  Future<void> writeSavedOnlinePlaylist(String sourceUrl, String uuid) =>
      _prefs.setString('$savedOnlinePlaylistPrefix$sourceUrl', uuid);

  final KeyValueStore _prefs;
  static Future<SettingsStore> open() async => SettingsStore.withStore(await SharedPreferencesStore.open());

  /// D-665, once per device: an install from before streaming-first has `device` stored by [writeSettings];
  /// it moves to `stream`. Only the preference changes: no file is touched, nothing is downloaded.
  Future<void> migrateStorageModeD665() async {
    if (!kEnableYoutube || _prefs.getBool(storageModeD665Key) == true) return;
    await _prefs.setString(PrefKeys.storageMode, StorageMode.stream.name);
    await _prefs.setBool(storageModeD665Key, true);
  }

  Set<int> _readSmartMixOff() {
    final raw = _prefs.get(PrefKeys.smartMixOff);
    if (raw is! List) return const {};
    return {for (final v in raw) ?int.tryParse('$v')};
  }

  /// A JSON map saved as a string; a value [parse] cannot read drops its entry, a damaged map is empty.
  Map<String, V> _readJsonMap<V>(String key, V? Function(Object?) parse) {
    final raw = _prefs.get(key);
    if (raw == null) return const {};
    if (raw is! String) {
      AppLog.w('$key has type ${raw.runtimeType}, ignored');
      return const {};
    }
    try {
      final m = jsonDecode(raw);
      if (m is Map) {
        final out = <String, V>{};
        for (final e in m.entries) {
          if (parse(e.value) case final V v) {
            out['${e.key}'] = v;
          } else {
            AppLog.w('$key: unknown value ${e.value} dropped');
          }
        }
        return out;
      }
    } on FormatException catch (e) {
      AppLog.w('$key unreadable, ignored', e);
    }
    return const {};
  }

  bool? _readSortAscending() {
    final v = _prefs.get(PrefKeys.librarySortAscending);
    if (v is bool?) return v;
    AppLog.w(
      'librarySortAscending has type ${v.runtimeType}, using the default',
    );
    return null;
  }

  AppSettings readSettings() => AppSettings(
    theme: _prefs.getString(PrefKeys.theme) ?? 'notte',
    accent: _prefs.getString(PrefKeys.accent) ?? 'viola',
    fontScale: _prefs.getDouble(PrefKeys.fontScale) ?? 1.0,
    compactMode: _prefs.getBool(PrefKeys.compactMode) ?? false,
    reducedMotion: _prefs.getBool(PrefKeys.reducedMotion) ?? false,
    spinCover: _prefs.getBool(PrefKeys.spinCover) ?? false,
    pauseOnZeroVolume: _prefs.getBool(PrefKeys.pauseOnZeroVolume) ?? false,
    blurredChrome: _prefs.getBool(PrefKeys.blurredChrome) ?? false,
    closeToTray: _prefs.getBool(closeToTrayKey) ?? closeToTrayDefault(),
    language: _prefs.getString(PrefKeys.language) ?? 'it',
    autoEnrich: _prefs.getBool(PrefKeys.autoEnrich) ?? true,
    autoLyrics: _prefs.getBool(PrefKeys.autoLyrics) ?? true,
    deezerMeta: _prefs.getBool(PrefKeys.deezerMeta) ?? true,
    acoustId: _prefs.getBool(PrefKeys.acoustId) ?? true,
    creditsDetails: _prefs.getBool(PrefKeys.creditsDetails) ?? true,
    romanization: _prefs.getBool(PrefKeys.romanization) ?? true,
    autoCuriosities: _prefs.getBool(PrefKeys.autoCuriosities) ?? true,
    showUndoSnackbar: _prefs.getBool(PrefKeys.showUndoSnackbar) ?? true,
    deviceName: _prefs.getString(PrefKeys.deviceName),
    normalizeVolume: _prefs.getBool(PrefKeys.normalizeVolume) ?? false,
    receiveFromLan: _prefs.getBool(PrefKeys.receiveFromLan) ?? false,
    jamLatencyMs: _prefs.getInt(PrefKeys.jamLatencyMs) ?? 0,
    librarySort: _prefs.getString(PrefKeys.librarySort) ?? 'recent',
    librarySortAscending: _readSortAscending(),
    playlistSorts: _readJsonMap(PrefKeys.playlistSorts, (v) => '$v'),
    podcastEpisodeOrder: _readJsonMap(PrefKeys.podcastEpisodeOrder, (v) => EpisodeOrder.values.asNameMap()[v]),
    playlistShuffles: _readJsonMap(PrefKeys.playlistShuffles, (v) => ShuffleMode.values.asNameMap()[v]),
    smartMixOff: _readSmartMixOff(),
    // Older versions always saved the key, so only a saved choice counts.
    libraryGrid: _prefs.getBool(PrefKeys.libraryGridChosen) == true ? _prefs.getBool(PrefKeys.libraryGrid) : null,
    libraryDensity: _prefs.getInt(PrefKeys.libraryDensity) ?? 1,
    recentSearches: _prefs.getStringList(PrefKeys.recentSearches) ?? const [],
    ytNoticeSeen: _prefs.getBool(PrefKeys.ytNoticeSeen) ?? false,
    onboardingDone: _prefs.getBool(PrefKeys.onboardingFinished) ?? false,
    recordHistory: _prefs.getBool(PrefKeys.recordHistory) ?? true,
    suggestContinueHere: _prefs.getBool(PrefKeys.suggestContinueHere) ?? true,
    downloadParallel: _prefs.getInt(PrefKeys.downloadParallel) ?? 2,
    downloadRateLimitKBps: _prefs.getInt(PrefKeys.downloadRateLimitKBps) ?? 0,
    streamCacheMb: _prefs.getInt(PrefKeys.streamCacheMb) ?? 1024,
    offlineAuto: _prefs.getBool(PrefKeys.offlineAuto) ?? false,
    offlineLists: _readOfflineLists(),
    offlineCapMb: _prefs.getInt(PrefKeys.offlineCapMb) ?? 2048,
    offlinePlaylists: _prefs.getStringList(PrefKeys.offlinePlaylists) ?? const [],
    resumeDevices: _prefs.getStringList(PrefKeys.resumeDevices) ?? const [],
    offlineBatteryNoticeSeen: _prefs.getBool(PrefKeys.offlineBatteryNoticeSeen) ?? false,
    downloadLocation: _prefs.getString(PrefKeys.downloadLocation) ?? '',
    autoBackup: _prefs.getBool(PrefKeys.autoBackup) ?? false,
    backupFolder: _prefs.getString(PrefKeys.backupFolder) ?? '',
    // Absent = streaming first (D-665); the lite build has no streaming, whatever was stored (a restored backup).
    storageMode: !kEnableYoutube
        ? StorageMode.device
        : _enum(StorageMode.values, PrefKeys.storageMode, kDefaultStorageMode),
    mobileData: _prefs.getBool(PrefKeys.mobileData) ?? false,
    mobileDataPrefetch: _prefs.getBool(PrefKeys.mobileDataPrefetch) ?? true,
    mobileDataEnrich: _prefs.getBool(PrefKeys.mobileDataEnrich) ?? false,
    mobileDataSuggestions: _prefs.getBool(PrefKeys.mobileDataSuggestions) ?? false,
    mobileDataReleases: _prefs.getBool(PrefKeys.mobileDataReleases) ?? true,
    // The old «downloadOriginal» switch is not read: MP3 was only ever the
    // default, so everyone moves to M4A.
    downloadFormat: _enum(DownloadFormat.values, PrefKeys.downloadFormat, DownloadFormat.m4a),
    downloadQuality: _enum(AudioQuality.values, PrefKeys.downloadQuality, AudioQuality.high),
    streamQuality: _enum(AudioQuality.values, PrefKeys.streamQuality, AudioQuality.high),
    importThresholds: MatchThresholds(
      sure: _prefs.getDouble(PrefKeys.importSureThreshold) ?? const MatchThresholds().sure,
      review: _prefs.getDouble(PrefKeys.importReviewThreshold) ?? const MatchThresholds().review,
    ),
    playbackSpeed: _prefs.getDouble(PrefKeys.playbackSpeed) ?? 1.0,
    eqEnabled: _prefs.getBool(PrefKeys.eqEnabled) ?? false,
    karaokeOn: _prefs.getBool(PrefKeys.karaokeOn) ?? false,
    showKaraoke: _prefs.getBool(PrefKeys.showKaraoke) ?? true,
    karaokeLevel: _prefs.getDouble(PrefKeys.karaokeLevel) ?? 0.2,
    eqSpeaker: _readEq('speaker'),
    eqHeadphones: _readEq('headphones'),
    transition: _enum(TransitionMode.values, PrefKeys.transition, TransitionMode.normal),
    crossfadeSeconds: _prefs.getInt(PrefKeys.crossfadeSeconds) ?? 6,
    crossfadePlainInAlbum: _prefs.getBool(PrefKeys.crossfadePlainInAlbum) ?? true,
    writeTagsToFiles: _prefs.getBool(PrefKeys.writeTagsToFiles) ?? false,
    tagsAlsoInFile: _prefs.getBool(PrefKeys.tagsAlsoInFile) ?? true,
    writeTagsAfterDownload: _prefs.getBool(PrefKeys.writeTagsAfterDownload) ?? true,
    shufflePlus: _prefs.getBool(PrefKeys.shufflePlus) ?? false,
    shufflePlusEvery: _prefs.getInt(PrefKeys.shufflePlusEvery) ?? 4,
    radioCountry: _prefs.getString(PrefKeys.radioCountry) ?? '',
    radioRegion: _prefs.getString(PrefKeys.radioRegion) ?? '',
    chartCountry: _prefs.getString(PrefKeys.chartCountry) ?? '',
    radioOnlyCountry: _prefs.getBool(PrefKeys.radioOnlyCountry) ?? false,
    iconFollow: _enum(IconFollow.values, PrefKeys.iconFollow, IconFollow.ask),
  ).copyWith(); // copyWith brings every value inside its range

  T _enum<T extends Enum>(List<T> values, String key, T fallback) => values.asNameMap()[_prefs.getString(key)] ?? fallback;

  List<OfflineList> _readOfflineLists() {
    final names = _prefs.getStringList(PrefKeys.offlineLists);
    if (names == null) return const AppSettings().offlineLists;
    final all = OfflineList.values.asNameMap();
    for (final n in names.where((n) => !all.containsKey(n))) {
      AppLog.w('offlineLists: unknown list $n dropped');
    }
    return [for (final n in names) ?all[n]];
  }

  EqProfile _readEq(String profile) => EqProfile(
    preset: _enum(EqPreset.values, '${PrefKeys.eqPresetPrefix}$profile', EqPreset.flat),
    custom: [
      for (final g in _prefs.getStringList('${PrefKeys.eqGainsPrefix}$profile') ?? const [])
        ?double.tryParse(g),
    ],
  );

  /// Saves [s] by writing only the keys whose value differs from [old] (default: what is stored now, so a
  /// stale copy of the settings in memory never decides what is written, F-202).
  Future<void> writeSettings(AppSettings s, {AppSettings? old}) => _write(s, old ?? readSettings());

  /// Writes every key of [s]: for a state with nothing stored to compare with (the fixtures of the settings tests).
  Future<void> writeAllSettings(AppSettings s) => _write(s, null);

  Future<void> _write(AppSettings s, AppSettings? old) async {
    final was = old == null ? null : _encode(old);
    for (final e in _encode(s).entries) {
      if (was == null || !_same(was[e.key], e.value)) await _put(e.key, e.value);
    }
    // The old «downloadOriginal» switch is gone: removed once, with the first save after the update.
    if (old == null || _prefs.get(PrefKeys.downloadOriginal) != null) await _prefs.remove(PrefKeys.downloadOriginal);
  }

  static bool _same(Object? a, Object? b) => a is List<String> ? b is List<String> && listEquals(a, b) : a == b;

  Future<bool> _put(String key, Object? v) => switch (v) {
    null => _prefs.remove(key),
    final String v => _prefs.setString(key, v),
    final bool v => _prefs.setBool(key, v),
    final int v => _prefs.setInt(key, v),
    final double v => _prefs.setDouble(key, v),
    final List<String> v => _prefs.setStringList(key, v),
    _ => throw ArgumentError('$key: ${v.runtimeType} is not a stored type'),
  };

  /// What [s] is in the preferences, by key: null = the key is absent.
  static Map<String, Object?> _encode(AppSettings s) {
    return {
      PrefKeys.theme: s.theme,
      PrefKeys.accent: s.accent,
      PrefKeys.fontScale: s.fontScale,
      PrefKeys.compactMode: s.compactMode,
      PrefKeys.reducedMotion: s.reducedMotion,
      PrefKeys.spinCover: s.spinCover,
      PrefKeys.pauseOnZeroVolume: s.pauseOnZeroVolume,
      PrefKeys.blurredChrome: s.blurredChrome,
      closeToTrayKey: s.closeToTray,
      PrefKeys.language: s.language,
      PrefKeys.autoEnrich: s.autoEnrich,
      PrefKeys.autoLyrics: s.autoLyrics,
      PrefKeys.deezerMeta: s.deezerMeta,
      PrefKeys.acoustId: s.acoustId,
      PrefKeys.creditsDetails: s.creditsDetails,
      PrefKeys.romanization: s.romanization,
      PrefKeys.autoCuriosities: s.autoCuriosities,
      PrefKeys.showUndoSnackbar: s.showUndoSnackbar,
      PrefKeys.normalizeVolume: s.normalizeVolume,
      PrefKeys.receiveFromLan: s.receiveFromLan,
      PrefKeys.jamLatencyMs: s.jamLatencyMs,
      PrefKeys.librarySort: s.librarySort,
      PrefKeys.librarySortAscending: s.librarySortAscending,
      PrefKeys.playlistSorts: jsonEncode(s.playlistSorts),
      PrefKeys.podcastEpisodeOrder: jsonEncode({for (final e in s.podcastEpisodeOrder.entries) e.key: e.value.name}),
      PrefKeys.playlistShuffles: jsonEncode({for (final e in s.playlistShuffles.entries) e.key: e.value.name}),
      PrefKeys.smartMixOff: [for (final i in s.smartMixOff.toList()..sort()) '$i'],
      PrefKeys.libraryGrid: s.libraryGrid,
      PrefKeys.libraryGridChosen: s.libraryGrid == null ? null : true,
      PrefKeys.libraryDensity: s.libraryDensity,
      PrefKeys.recentSearches: s.recentSearches,
      PrefKeys.ytNoticeSeen: s.ytNoticeSeen,
      PrefKeys.onboardingFinished: s.onboardingDone,
      PrefKeys.recordHistory: s.recordHistory,
      PrefKeys.suggestContinueHere: s.suggestContinueHere,
      PrefKeys.downloadParallel: s.downloadParallel,
      PrefKeys.downloadRateLimitKBps: s.downloadRateLimitKBps,
      PrefKeys.downloadFormat: s.downloadFormat.name,
      PrefKeys.downloadQuality: s.downloadQuality.name,
      PrefKeys.streamQuality: s.streamQuality.name,
      PrefKeys.streamCacheMb: s.streamCacheMb,
      PrefKeys.offlineAuto: s.offlineAuto,
      PrefKeys.offlineLists: [for (final l in s.offlineLists) l.name],
      PrefKeys.offlineCapMb: s.offlineCapMb,
      PrefKeys.offlinePlaylists: s.offlinePlaylists,
      PrefKeys.resumeDevices: s.resumeDevices,
      PrefKeys.offlineBatteryNoticeSeen: s.offlineBatteryNoticeSeen,
      PrefKeys.downloadLocation: s.downloadLocation,
      PrefKeys.autoBackup: s.autoBackup,
      PrefKeys.backupFolder: s.backupFolder,
      PrefKeys.storageMode: s.storageMode.name,
      PrefKeys.mobileData: s.mobileData,
      PrefKeys.mobileDataPrefetch: s.mobileDataPrefetch,
      PrefKeys.mobileDataEnrich: s.mobileDataEnrich,
      PrefKeys.mobileDataSuggestions: s.mobileDataSuggestions,
      PrefKeys.mobileDataReleases: s.mobileDataReleases,
      PrefKeys.importSureThreshold: s.importThresholds.sure,
      PrefKeys.importReviewThreshold: s.importThresholds.review,
      PrefKeys.playbackSpeed: s.playbackSpeed,
      PrefKeys.eqEnabled: s.eqEnabled,
      PrefKeys.karaokeOn: s.karaokeOn,
      PrefKeys.showKaraoke: s.showKaraoke,
      PrefKeys.karaokeLevel: s.karaokeLevel,
      for (final (name, p) in [('speaker', s.eqSpeaker), ('headphones', s.eqHeadphones)]) ...{
        '${PrefKeys.eqPresetPrefix}$name': p.preset.name,
        '${PrefKeys.eqGainsPrefix}$name': [for (final g in p.custom) '$g'],
      },
      PrefKeys.transition: s.transition.name,
      PrefKeys.crossfadeSeconds: s.crossfadeSeconds,
      PrefKeys.crossfadePlainInAlbum: s.crossfadePlainInAlbum,
      PrefKeys.writeTagsToFiles: s.writeTagsToFiles,
      PrefKeys.tagsAlsoInFile: s.tagsAlsoInFile,
      PrefKeys.writeTagsAfterDownload: s.writeTagsAfterDownload,
      PrefKeys.shufflePlus: s.shufflePlus,
      PrefKeys.shufflePlusEvery: s.shufflePlusEvery,
      PrefKeys.radioCountry: s.radioCountry,
      PrefKeys.radioRegion: s.radioRegion,
      PrefKeys.chartCountry: s.chartCountry,
      PrefKeys.radioOnlyCountry: s.radioOnlyCountry,
      PrefKeys.iconFollow: s.iconFollow.name,
      PrefKeys.deviceName: s.deviceName == null || s.deviceName!.isEmpty ? null : s.deviceName,
    };
  }

  /// Stable random id of this installation (used to recognise devices).
  Future<String> deviceId() async {
    final existing = _prefs.getString(PrefKeys.deviceId);
    if (existing != null && existing.length >= 16) return existing;
    final r = Random.secure();
    final id = List.generate(
      16,
      (_) => r.nextInt(256),
    ).map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    await _prefs.setString(PrefKeys.deviceId, id);
    return id;
  }

  /// The paired devices, as written by `TrustedDevices.encode`.
  String? readTrustedDevicesRaw() => _prefs.getString(PrefKeys.trustedDevices);

  Future<void> writeTrustedDevicesRaw(String raw) =>
      _prefs.setString(PrefKeys.trustedDevices, raw);

  /// Remote Jam brokers, JSON `[{host, port, tls}]` (null = the defaults).
  String? readJamBrokersRaw() => _prefs.getString(PrefKeys.jamBrokers);

  Future<void> writeJamBrokersRaw(String? raw) => raw == null
      ? _prefs.remove(PrefKeys.jamBrokers)
      : _prefs.setString(PrefKeys.jamBrokers, raw);

  /// «Accetta gli amici senza chiedere» of the remote Jam: off unless turned on (R-145).
  bool readJamAutoAcceptFriends() =>
      _prefs.getBool(PrefKeys.jamAutoAcceptFriends) ?? false;

  Future<void> writeJamAutoAcceptFriends(bool v) =>
      _prefs.setBool(PrefKeys.jamAutoAcceptFriends, v);

  /// «Cerca Jam vicine» (Bluetooth): on, false after a refused permission (R-138).
  bool readJamNearbyScan() => _prefs.getBool(PrefKeys.jamNearbyScan) ?? true;

  Future<void> writeJamNearbyScan(bool v) => _prefs.setBool(PrefKeys.jamNearbyScan, v);

  /// The Bluetooth permission sheet has been shown once.
  bool readJamBlePermAsked() => _prefs.getBool(PrefKeys.jamBlePermAsked) ?? false;

  Future<void> writeJamBlePermAsked(bool v) =>
      _prefs.setBool(PrefKeys.jamBlePermAsked, v);

  /// The user's own themes, as written by `CustomThemes.encode`.
  String? readCustomThemesRaw() => _prefs.getString(PrefKeys.customThemes);

  Future<void> writeCustomThemesRaw(String raw) =>
      _prefs.setString(PrefKeys.customThemes, raw);

  /// «Controlla all'avvio» for new versions: off unless the user turns it on.
  bool readCheckUpdatesOnStart() =>
      _prefs.getBool(PrefKeys.checkUpdatesOnStart) ?? false;

  Future<void> writeCheckUpdatesOnStart(bool on) =>
      _prefs.setBool(PrefKeys.checkUpdatesOnStart, on);

  /// Day (days since the epoch) of the last check made at start-up.
  int readLastUpdateCheckDay() => _prefs.getInt(PrefKeys.lastUpdateCheckDay) ?? 0;

  Future<void> writeLastUpdateCheckDay(int day) =>
      _prefs.setInt(PrefKeys.lastUpdateCheckDay, day);

  bool get flatpakNoticeShown => _prefs.getBool(flatpakNoticeShownKey) ?? false;

  Future<void> markFlatpakNoticeShown() => _prefs.setBool(flatpakNoticeShownKey, true);

  bool get moveOfferSeen => _prefs.getBool(moveOfferSeenKey) ?? false;

  Future<void> markMoveOfferSeen() => _prefs.setBool(moveOfferSeenKey, true);

  String? readWindowBounds() => _prefs.getString(windowBoundsKey);

  Future<void> writeWindowBounds(String v) => _prefs.setString(windowBoundsKey, v);

  String? readLastSeenVersion() => _prefs.getString(lastSeenVersionKey);

  Future<void> writeLastSeenVersion(String v) => _prefs.setString(lastSeenVersionKey, v);

  /// Background enrichment bookmark: id of the last track tried (0 = none).
  /// Device-bound, never in a backup.
  int get enrichMark => _prefs.getInt(enrichMarkKey) ?? 0;
  Future<void> writeEnrichMark(int id) => _prefs.setInt(enrichMarkKey, id);

  /// Recognition re-pass (R-176): the bookmark is kept as `version:id` and only
  /// holds for [kRecogVersion]; [recogPassDone] is the version it finished for.
  /// Device-bound, never in a backup.
  int get recogPassAfter {
    final parts = (_prefs.getString(recogPassAfterKey) ?? '').split(':');
    return parts.length == 2 && int.tryParse(parts[0]) == kRecogVersion
        ? int.tryParse(parts[1]) ?? 0
        : 0;
  }

  Future<void> writeRecogPassAfter(int id) =>
      _prefs.setString(recogPassAfterKey, '$kRecogVersion:$id');
  int get recogPassDone => _prefs.getInt(recogPassDoneKey) ?? 0;
  Future<void> writeRecogPassDone(int v) => _prefs.setInt(recogPassDoneKey, v);

  /// Genre re-read of the existing library (D-390): the last track done, and the
  /// `kGenreRereadVersion` it finished for. Device-bound (track ids), never in a backup.
  int get genreRereadAfter => _prefs.getInt(genreRereadAfterKey) ?? 0;
  Future<void> writeGenreRereadAfter(int id) =>
      _prefs.setInt(genreRereadAfterKey, id);
  int get genreRereadDone => _prefs.getInt(genreRereadDoneKey) ?? 0;
  Future<void> writeGenreRereadDone(int v) =>
      _prefs.setInt(genreRereadDoneKey, v);

  // New releases of followed artists (phase 34).

  /// «Più ascoltati»: follow the most listened artists automatically (off).
  bool get releasesTopArtists => _prefs.getBool(PrefKeys.releasesTopArtists) ?? false;
  Future<void> writeReleasesTopArtists(bool on) =>
      _prefs.setBool(PrefKeys.releasesTopArtists, on);

  /// A notification for new releases (Android).
  bool get releasesNotify => _prefs.getBool(PrefKeys.releasesNotify) ?? true;
  Future<void> writeReleasesNotify(bool on) =>
      _prefs.setBool(PrefKeys.releasesNotify, on);

  /// The general «Usa i dati mobili» alone: podcasts have no exception of their own (F-609).
  bool get podcastsOnMobile => _prefs.getBool(PrefKeys.mobileData) ?? false;

  /// Daily podcast round in the background (F-609); belongs to this device.
  bool get podcastsBackground => _prefs.getBool(PrefKeys.podcastsBackground) ?? true;
  Future<void> writePodcastsBackground(bool on) => _prefs.setBool(PrefKeys.podcastsBackground, on);

  /// The `uuid` of the «Da Shazam» playlist, once created.
  String? readShazamPlaylistUuid() => _prefs.getString(PrefKeys.shazamPlaylistUuid);
  Future<void> writeShazamPlaylistUuid(String uuid) =>
      _prefs.setString(PrefKeys.shazamPlaylistUuid, uuid);

  /// The release round may run on mobile data (general switch or its exception, D-863).
  bool get releasesOnMobile => (_prefs.getBool(PrefKeys.mobileData) ?? false) || (_prefs.getBool(PrefKeys.mobileDataReleases) ?? true);

  /// The Home card about «Più ascoltati» was answered (either way).
  bool get releasesTopCardSeen =>
      _prefs.getBool(PrefKeys.releasesTopCardSeen) ?? false;
  Future<void> writeReleasesTopCardSeen(bool seen) =>
      _prefs.setBool(PrefKeys.releasesTopCardSeen, seen);

  /// Start of the last round, and the earliest time for another after a 429
  /// (epoch ms; null = none).
  int? get releasesLastRunAt => _prefs.getInt(PrefKeys.releasesLastRunAt);
  int? get releasesRetryAt => _prefs.getInt(PrefKeys.releasesRetryAt);
  int? get releasesLastNotifiedAt => _prefs.getInt(PrefKeys.releasesLastNotifiedAt);

  /// Volume the stream cache was opened on at the last start (`''` = internal; null = never recorded).
  String? get streamCacheVolume => _prefs.getString(PrefKeys.streamCacheVolume);
  Future<void> writeStreamCacheVolume(String v) => _prefs.setString(PrefKeys.streamCacheVolume, v);

  /// Time of the last automatic backup (epoch ms; null = none).
  int? get backupLastAt => _prefs.getInt(PrefKeys.backupLastAt);
  Future<void> writeBackupLastAt(int ms) => _prefs.setInt(PrefKeys.backupLastAt, ms);

  Future<void> writeReleasesLastRunAt(int ms) =>
      _prefs.setInt(PrefKeys.releasesLastRunAt, ms);
  Future<void> writeReleasesLastNotifiedAt(int ms) =>
      _prefs.setInt(PrefKeys.releasesLastNotifiedAt, ms);
  Future<void> writeReleasesRetryAt(int? ms) => ms == null
      ? _prefs.remove(PrefKeys.releasesRetryAt)
      : _prefs.setInt(PrefKeys.releasesRetryAt, ms);

  /// Duplicate groups the user marked «not duplicates» (`DuplicateGroup.key`).
  Set<String> readNotDuplicates() =>
      (_prefs.getStringList(PrefKeys.notDuplicates) ?? const []).toSet();

  /// Tracks the user marked «va bene così» in «Da revisionare» (track ids).
  Set<int> readReviewDismissed() =>
      (_prefs.getStringList(PrefKeys.reviewDismissed) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  /// Tracks the second opinion of YouTube Music already looked at, so opening
  /// «Da revisionare» does not ask again (track ids).
  Set<int> readReviewChecked() =>
      (_prefs.getStringList(PrefKeys.reviewChecked) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  /// Tracks whose synced lyrics are switched off: the plain text is shown (track ids).
  Set<int> readUnsyncedLyrics() =>
      (_prefs.getStringList(unsyncedLyricsKey) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  /// Tracks whose lyrics were typed or pasted in the editor (track ids).
  Set<int> readHandWrittenLyrics() =>
      (_prefs.getStringList(handWrittenLyricsKey) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  /// Transliterations typed by hand: track id -> text, one line per lyrics line.
  Map<int, String> readManualRomanizations() {
    try {
      final raw = _prefs.getString(manualRomanizationKey);
      if (raw == null) return const {};
      final m = jsonDecode(raw);
      if (m is Map) {
        return {
          for (final e in m.entries)
            if (int.tryParse('${e.key}') != null && e.value is String)
              int.parse('${e.key}'): e.value as String,
        };
      }
    } on Object catch (e, st) {
      AppLog.w('manual transliterations unreadable, starting empty', e, st);
    }
    return const {};
  }

  DaylistConfig readDaylistConfig() =>
      DaylistConfig.fromJsonString(_prefs.getString(daylistSlotsKey));

  Future<void> writeDaylistConfig(DaylistConfig c) =>
      _prefs.setString(daylistSlotsKey, c.toJsonString());

  MoodTable readMoodTable() =>
      MoodTable.fromJsonString(_prefs.getString(moodTableKey));

  Future<void> writeMoodTable(MoodTable t) =>
      _prefs.setString(moodTableKey, t.toJsonString());

  /// Slots, quotas and table back to the defaults.
  Future<void> resetDaylist() async {
    await resetDaylistSlots();
    await resetMoodTable();
  }

  /// Only the slots: the key goes, so the backup does not carry the defaults.
  Future<void> resetDaylistSlots() => _prefs.remove(daylistSlotsKey);

  Future<void> resetMoodTable() => _prefs.remove(moodTableKey);

  SavedPlayback readPlayback() {
    final ids = (_prefs.getStringList(PrefKeys.lastQueueIds) ?? const [])
        .map(int.tryParse)
        .whereType<int>()
        .toList();
    final repeat = _enum(PlayRepeat.values, PrefKeys.repeat, PlayRepeat.off);
    return SavedPlayback(
      queueIds: ids,
      index: _prefs.getInt(PrefKeys.lastIndex) ?? 0,
      positionMs: _prefs.getInt(PrefKeys.lastPositionMs) ?? 0,
      volume: _prefs.getDouble(PrefKeys.volume) ?? 1.0,
      shuffle: _prefs.getBool(PrefKeys.shuffle) ?? false,
      repeat: repeat,
      contextKind: _prefs.getInt(PrefKeys.lastContextKind),
      contextName: _prefs.getString(PrefKeys.lastContextName),
      // Not a string (a hand-edited file): no key, the queue still comes back.
      listKey: _prefs.get(PrefKeys.lastListKey) is String ? _prefs.getString(PrefKeys.lastListKey) : null,
      userAhead: _prefs.getInt(PrefKeys.lastQueueUser) ?? 0,
    );
  }

  Future<void> writePlayback(SavedPlayback s) async {
    await _prefs.setStringList(PrefKeys.lastQueueIds, [
      for (final id in s.queueIds) '$id',
    ]);
    await _prefs.setInt(PrefKeys.lastQueueUser, s.userAhead);
    await _prefs.setInt(PrefKeys.lastIndex, s.index);
    await _prefs.setInt(PrefKeys.lastPositionMs, s.positionMs);
    await _prefs.setDouble(PrefKeys.volume, s.volume);
    await _prefs.setBool(PrefKeys.shuffle, s.shuffle);
    await _prefs.setString(PrefKeys.repeat, s.repeat.name);
    final kind = s.contextKind, name = s.contextName;
    await (kind == null
        ? _prefs.remove(PrefKeys.lastContextKind)
        : _prefs.setInt(PrefKeys.lastContextKind, kind));
    await (name == null
        ? _prefs.remove(PrefKeys.lastContextName)
        : _prefs.setString(PrefKeys.lastContextName, name));
    final key = s.listKey;
    await (key == null
        ? _prefs.remove(PrefKeys.lastListKey)
        : _prefs.setString(PrefKeys.lastListKey, key));
  }

  /// The queue and shuffle mode a restart in the middle of a Jam must find (D-341);
  /// an empty queue means: only the mode. [plus]: Shuffle+ rather than plain shuffle.
  ({SavedPlayback queue, bool plus})? readJamAside() {
    final raw = _prefs.getString(PrefKeys.jamAside);
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return (
      queue: SavedPlayback(
        queueIds: [for (final i in j['ids'] as List) i as int],
        index: j['index'] as int,
        positionMs: j['ms'] as int,
        shuffle: j['shuffle'] as bool,
      ),
      plus: j['plus'] as bool,
    );
  }

  Future<void> writeJamAside(SavedPlayback q, {required bool plus}) =>
      _prefs.setString(
        PrefKeys.jamAside,
        jsonEncode({
          'ids': q.queueIds,
          'index': q.index,
          'ms': q.positionMs,
          'shuffle': q.shuffle,
          'plus': plus,
        }),
      );

  Future<void> clearJamAside() => _prefs.remove(PrefKeys.jamAside);

  /// When the last Exportify sync ended (ms since epoch); null if never.
  int? readExportifyLastSyncAt() => _prefs.getInt(PrefKeys.exportifyLastSyncAt);

  Future<void> writeExportifyLastSyncAt(int ms) =>
      _prefs.setInt(PrefKeys.exportifyLastSyncAt, ms);

  /// Right-hand panel of the desktop shell (`SidePanel.name`); none = closed.
  String? readSidePanel() => _prefs.getString(PrefKeys.sidePanel);

  Future<void> writeSidePanel(String name) => _prefs.setString(PrefKeys.sidePanel, name);
}
