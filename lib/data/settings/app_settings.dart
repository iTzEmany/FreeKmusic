import '../../core/audio/audio_prefs.dart';
import '../../core/constants.dart' show kEnableYoutube;
import '../../core/match_thresholds.dart';
import '../../core/online/yt_types.dart' show AudioQuality, DownloadFormat;
import '../../core/shuffle_mode.dart';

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
    this.backgroundEnrich = true,
    this.playerBars = false,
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
    this.listSorts = const {},
    this.playlistSorts = const {},
    this.podcastEpisodeOrder = const {},
    this.playlistShuffles = const {},
    this.smartMixOff = const {},
    this.libraryGrid,
    this.libraryDensity = 1,
    this.recentSearches = const [],
    this.recentLibrarySearches = const [],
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
    this.podcastChartCountry = '',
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

  /// Android: the library completion goes on away from the app (D-1556).
  final bool backgroundEnrich;

  /// Frequency bars around the cover in the player.
  final bool playerBars;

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

  /// Library order: a `SortKey` name (title is stored as `alpha`).
  final String librarySort;

  /// Direction of [librarySort]; null = the criterion's own (latest/most first).
  final bool? librarySortAscending;

  /// The order chosen for each screen, by `ListScreen.name`: «criterion:asc|desc» (see `list_sorts.dart`).
  /// Entries not known here are kept as they are, for the newer app that wrote them.
  final Map<String, String> listSorts;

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

  /// Searches typed in the Library (Enter or a tapped result), newest first, at most 10 (D-1048).
  final List<String> recentLibrarySearches;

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
  /// region id chosen for «Vicino a me» (empty = still to ask); search only
  /// inside the country.
  final String radioCountry, radioRegion;

  /// Country of the Top 20 charts (ISO code); empty = follow the device locale.
  final String chartCountry;

  /// Country of the podcast charts: empty = «Nel mondo», else two capital letters.
  final String podcastChartCountry;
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
    bool? backgroundEnrich,
    bool? playerBars,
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
    Map<String, String>? listSorts,
    Map<String, String>? playlistSorts,
    Map<String, EpisodeOrder>? podcastEpisodeOrder,
    Map<String, ShuffleMode>? playlistShuffles,
    Set<int>? smartMixOff,
    bool? libraryGrid,
    int? libraryDensity,
    List<String>? recentSearches,
    List<String>? recentLibrarySearches,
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
    String? podcastChartCountry,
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
    backgroundEnrich: backgroundEnrich ?? this.backgroundEnrich,
    playerBars: playerBars ?? this.playerBars,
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
    listSorts: listSorts ?? this.listSorts,
    playlistSorts: playlistSorts ?? this.playlistSorts,
    podcastEpisodeOrder: podcastEpisodeOrder ?? this.podcastEpisodeOrder,
    playlistShuffles: playlistShuffles ?? this.playlistShuffles,
    smartMixOff: smartMixOff ?? this.smartMixOff,
    libraryGrid: clearLibraryGrid ? null : libraryGrid ?? this.libraryGrid,
    libraryDensity: libraryDensity ?? this.libraryDensity,
    recentSearches: recentSearches ?? this.recentSearches,
    recentLibrarySearches: recentLibrarySearches ?? this.recentLibrarySearches,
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
    podcastChartCountry: podcastChartCountry ?? this.podcastChartCountry,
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
    final podcasts = podcastChartCountry.toUpperCase();
    final podcastCountry = RegExp(r'^[A-Z]{2}$').hasMatch(podcasts) ? podcasts : '';
    // compareTo, not ==: a NaN must count as unchanged, or this would never stop.
    bool same(double a, double b) => a.compareTo(b) == 0;
    if (same(t.sure, importThresholds.sure) && same(t.review, importThresholds.review) && same(speed, playbackSpeed) &&
        same(level, karaokeLevel) && density == libraryDensity && parallel == downloadParallel && cache == streamCacheMb &&
        cap == offlineCapMb && fade == crossfadeSeconds && every == shufflePlusEvery && podcastCountry == podcastChartCountry) {
      return this;
    }
    return copyWith(importThresholds: t, libraryDensity: density, downloadParallel: parallel, streamCacheMb: cache,
        offlineCapMb: cap, playbackSpeed: speed, karaokeLevel: level, crossfadeSeconds: fade, shufflePlusEvery: every,
        podcastChartCountry: podcastCountry);
  }
}
