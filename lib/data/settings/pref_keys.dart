/// Every preference key of the app, once. The classes of keys (device-bound, id-keyed, synced, retired) are
/// defined below, beside the names, and are the only lists: the backup, the restore and the sync read them.
/// A new key is added here and put in exactly one class of `test/data/settings_keys_classification_test.dart`.
abstract final class PrefKeys {
  static const accent = 'accent';
  static const acoustId = 'acoustId';
  static const autoBackup = 'autoBackup';
  static const autoCuriosities = 'autoCuriosities';
  static const autoEnrich = 'autoEnrich';
  static const autoLyrics = 'autoLyrics';
  static const backupFolder = 'backupFolder';
  static const backgroundEnrich = 'backgroundEnrich';
  static const backupLastAt = 'backupLastAt';
  static const blurredChrome = 'blurredChrome';
  static const chartCountry = 'chartCountry';
  static const podcastChartCountry = 'podcastChartCountry';
  static const checkUpdatesOnStart = 'checkUpdatesOnStart';
  static const closeToTray = 'closeToTray';
  static const compactMode = 'compactMode';
  static const creditsDetails = 'creditsDetails';
  static const crossfadePlainInAlbum = 'crossfadePlainInAlbum';
  static const crossfadeSeconds = 'crossfadeSeconds';
  static const customThemes = 'customThemes';
  static const daylistMoodTable = 'daylistMoodTable';
  static const daylistSlots = 'daylistSlots';
  static const deezerGwPausedUntil = 'deezerGwPausedUntil';
  static const deezerMeta = 'deezerMeta';
  static const deviceId = 'deviceId';
  static const deviceName = 'deviceName';
  static const discogsToken = 'discogsToken';
  static const downloadFormat = 'downloadFormat';
  static const downloadLocation = 'downloadLocation';
  static const downloadOriginal = 'downloadOriginal';
  static const downloadParallel = 'downloadParallel';
  static const downloadQuality = 'downloadQuality';
  static const downloadRateLimitKBps = 'downloadRateLimitKBps';
  static const enrichBgLast = 'enrichBgLast';
  static const enrichCurioMark = 'enrichCurioMark';
  static const enrichMark = 'enrichMark';
  static const enrichOnMetered = 'enrichOnMetered';
  static const enrichPaused = 'enrichPaused';
  static const eqEnabled = 'eqEnabled';
  static const eqGainsHeadphones = 'eqGains.headphones';
  static const eqGainsSpeaker = 'eqGains.speaker';
  static const eqPresetHeadphones = 'eqPreset.headphones';
  static const eqPresetSpeaker = 'eqPreset.speaker';
  static const exportifyLastSyncAt = 'exportifyLastSyncAt';
  static const exportifyOpenedAt = 'exportifyOpenedAt';
  static const exportifyRemindDays = 'exportifyRemindDays';
  static const exportifySnoozeUntil = 'exportifySnoozeUntil';
  static const flatpakNoticeShown = 'flatpakNoticeShown';
  static const fontScale = 'fontScale';
  static const genreRereadAfter = 'genreRereadAfter';
  static const genreRereadDone = 'genreRereadDone';
  static const genreStylesOpen = 'genreStylesOpen';
  static const handWrittenLyrics = 'handWrittenLyrics';
  static const iconFollow = 'iconFollow';
  static const idPrefsImported = 'idPrefsImported';
  static const importDownloadToo = 'importDownloadToo.';
  static const importReviewThreshold = 'importReviewThreshold';
  static const importSureThreshold = 'importSureThreshold';
  static const jamAnnounceKey = 'jamAnnounceKey';
  static const jamAside = 'jamAside';
  static const jamAutoAcceptFriends = 'jamAutoAcceptFriends';
  static const jamBlePermAsked = 'jamBlePermAsked';
  static const jamAlways = 'jamAlways';
  static const jamBlocked = 'jamBlocked';
  static const jamBrokers = 'jamBrokers';
  static const jamFriends = 'jamFriends';
  static const jamLatencyMs = 'jamLatencyMs';
  static const jamNearbyScan = 'jamNearbyScan';
  static const jamSuspended = 'jamSuspended';
  static const karaokeLevel = 'karaokeLevel';
  static const karaokeOn = 'karaokeOn';
  static const language = 'language';
  static const lastContextKind = 'lastContextKind';
  static const lastContextName = 'lastContextName';
  static const lastIndex = 'lastIndex';
  static const lastListKey = 'lastListKey';
  static const lastPositionMs = 'lastPositionMs';
  static const lastQueueIds = 'lastQueueIds';
  static const lastQueueUser = 'lastQueueUser';
  static const lastSeenVersion = 'lastSeenVersion';
  static const lastUpdateCheckDay = 'lastUpdateCheckDay';
  static const libraryDensity = 'libraryDensity';
  static const libraryGrid = 'libraryGrid';
  static const libraryGridChosen = 'libraryGridChosen';
  static const librarySort = 'librarySort';
  static const librarySortAscending = 'librarySortAscending';
  static const listSorts = 'listSorts';
  static const manualRomanization = 'manualRomanization';
  static const mobileData = 'mobileData';
  static const mobileDataEnrich = 'mobileData.enrich';
  static const mobileDataMigrated = 'mobileData.migrated';
  static const mobileDataPrefetch = 'mobileData.prefetch';
  static const mobileDataReleases = 'mobileData.releases';
  static const mobileDataSuggestions = 'mobileData.suggestions';
  static const moveOfferSeen = 'moveOfferSeen';
  static const mp3DurationFix1 = 'mp3DurationFix1';
  static const normalizeVolume = 'normalizeVolume';
  static const notDuplicates = 'notDuplicates';
  static const offlineAuto = 'offlineAuto';
  static const offlineBatteryNoticeSeen = 'offlineBatteryNoticeSeen';
  static const offlineCapMb = 'offlineCapMb';
  static const offlineLists = 'offlineLists';
  static const offlinePlaylists = 'offlinePlaylists';
  static const onboardingFinished = 'onboardingFinished';
  static const pauseOnZeroVolume = 'pauseOnZeroVolume';
  static const playbackSession = 'playbackSession';
  static const playbackSpeed = 'playbackSpeed';
  static const playlistShuffles = 'playlistShuffles';
  static const playlistSorts = 'playlistSorts';
  static const podcastEpisodeOrder = 'podcastEpisodeOrder';
  static const podcastsBackground = 'podcastsBackground';
  static const prefetchOnMobile = 'prefetchOnMobile';
  static const radioCountry = 'radioCountry';
  static const radioDataNoticeSeen = 'radioDataNoticeSeen';
  static const radioOnlyCountry = 'radioOnlyCountry';
  static const radioRefreshedAt = 'radioRefreshedAt';
  static const radioRegion = 'radioRegion';
  static const receiveFromLan = 'receiveFromLan';
  static const recentSearches = 'recentSearches';
  static const recentLibrarySearches = 'recentLibrarySearches';
  static const recogPassAfter = 'recogPassAfter';
  static const recogPassDone = 'recogPassDone';
  static const recordHistory = 'recordHistory';
  static const reducedMotion = 'reducedMotion';
  static const releasesLastNotifiedAt = 'releasesLastNotifiedAt';
  static const releasesLastRunAt = 'releasesLastRunAt';
  static const releasesNotify = 'releasesNotify';
  static const releasesRetryAt = 'releasesRetryAt';
  static const releasesTopArtists = 'releasesTopArtists';
  static const releasesTopCardSeen = 'releasesTopCardSeen';
  static const releasesUnmeteredOnly = 'releasesUnmeteredOnly';
  static const repeat = 'repeat';
  static const resumeDevices = 'resumeDevices';
  static const reviewChecked = 'reviewChecked';
  static const reviewDismissed = 'reviewDismissed';
  static const romanization = 'romanization';
  static const savedOnlinePlaylist = 'savedOnlinePlaylist.';
  static const scanNeedsPermission = 'scan_needs_permission';
  static const sharedUnknownCoverFix1 = 'sharedUnknownCoverFix1';
  static const shazamAutoDownload = 'shazamAutoDownload';
  static const shazamPlaylistUuid = 'shazamPlaylistUuid';
  static const showKaraoke = 'showKaraoke';
  static const showUndoSnackbar = 'showUndoSnackbar';
  static const shuffle = 'shuffle';
  static const shufflePlus = 'shufflePlus';
  static const shufflePlusEvery = 'shufflePlusEvery';
  static const shufflePlusUnmeteredOnly = 'shufflePlusUnmeteredOnly';
  static const sidePanel = 'sidePanel';
  static const sidebarCollapsed = 'sidebarCollapsed';
  static const smartMixOff = 'smartMixOff';
  static const speakerJamAnswers = 'speakerJam.answers';
  static const speakerJamEnabled = 'speakerJam.enabled';
  static const speakerJamPermissionAsked = 'speakerJam.permissionAsked';
  static const spinCover = 'spinCover';
  static const playerBars = 'playerBars';
  static const playerBarsD1549 = 'playerBarsD1549';
  static const storageMode = 'storageMode';
  static const storageModeD665 = 'storageModeD665';
  static const streamCacheMb = 'streamCacheMb';
  static const streamCacheVolume = 'streamCacheVolume';
  static const streamQuality = 'streamQuality';
  static const suggestContinueHere = 'suggestContinueHere';
  static const tagsAlsoInFile = 'tagsAlsoInFile';
  static const theme = 'theme';
  static const transition = 'transition';
  static const trustedDevices = 'trustedDevices';
  static const unsyncedLyrics = 'unsyncedLyrics';
  static const volume = 'volume';
  static const widgetArtist = 'widget.artist';
  static const widgetCover = 'widget.cover';
  static const widgetPlaying = 'widget.playing';
  static const widgetReadyAt = 'widget.readyAt';
  static const widgetStamp = 'widget.stamp';
  static const widgetTitle = 'widget.title';
  static const windowBounds = 'windowBounds';
  static const writeTagsAfterDownload = 'writeTagsAfterDownload';
  static const writeTagsToFiles = 'writeTagsToFiles';
  static const ytNoticeSeen = 'ytNoticeSeen';

  /// Key families: the part after the prefix is an id, a url or a name.
  static const importDownloadTooPrefix = 'importDownloadToo.'; // one per import (D-665)
  static const savedOnlinePlaylistPrefix = 'savedOnlinePlaylist.'; // one per online page
  static const eqPresetPrefix = 'eqPreset.'; // + `speaker` / `headphones`
  static const eqGainsPrefix = 'eqGains.';
  static const speakerJamPrefix = 'speakerJam.';
  static const widgetPrefix = 'widget.'; // read by the Android widget (native code)
}

/// Families of device-bound keys (a prefix check; see [isDeviceBound]).
const kDeviceBoundPrefixes = [
  PrefKeys.importDownloadTooPrefix,
  PrefKeys.savedOnlinePlaylistPrefix,
  PrefKeys.speakerJamPrefix,
  PrefKeys.widgetPrefix,
];

/// Settings that belong to this device and never travel in a backup or a sync (the families are
/// [kDeviceBoundPrefixes]).
const kDeviceBoundKeys = {
  PrefKeys.deviceId,
  PrefKeys.deviceName,
  PrefKeys.trustedDevices,
  PrefKeys.jamBlocked,
  PrefKeys.jamAlways,
  PrefKeys.jamSuspended,
  PrefKeys.jamFriends,
  PrefKeys.jamAnnounceKey,
  PrefKeys.discogsToken, // the user's own key: never leaves this device
  PrefKeys.enrichBgLast,
  PrefKeys.enrichCurioMark,
  PrefKeys.enrichMark,
  PrefKeys.enrichPaused,
  PrefKeys.flatpakNoticeShown,
  PrefKeys.moveOfferSeen,
  PrefKeys.recogPassAfter,
  PrefKeys.recogPassDone,
  PrefKeys.genreRereadAfter,
  PrefKeys.genreRereadDone,
  PrefKeys.genreStylesOpen,
  PrefKeys.storageModeD665,
  PrefKeys.playerBarsD1549,
  PrefKeys.lastSeenVersion,
  PrefKeys.closeToTray,
  PrefKeys.windowBounds,
  // State of this device's own sessions: a copy would be wrong (or skip a prompt) elsewhere.
  PrefKeys.jamBlePermAsked,
  PrefKeys.lastUpdateCheckDay,
  PrefKeys.releasesRetryAt,
  PrefKeys.releasesLastNotifiedAt,
  PrefKeys.podcastsBackground,
  PrefKeys.radioRefreshedAt,
  PrefKeys.scanNeedsPermission,
  // Folders, time of the weekly backup (R-241) and the network door of this device.
  PrefKeys.autoBackup,
  PrefKeys.backupFolder,
  PrefKeys.backupLastAt,
  PrefKeys.downloadLocation,
  PrefKeys.receiveFromLan,
  PrefKeys.streamCacheVolume,
  // Layout of this screen (D-739): list/grid and its density stay on the PC.
  PrefKeys.libraryGrid,
  PrefKeys.libraryGridChosen,
  PrefKeys.libraryDensity,
  PrefKeys.sidePanel,
  PrefKeys.sidebarCollapsed,
  // Bluetooth addresses of this phone's own devices (R-339).
  PrefKeys.resumeDevices,
  // Whether this database already holds the per-track preferences (F-306): a restore or a move clears it instead.
  PrefKeys.idPrefsImported,
};

bool isDeviceBound(String k) => kDeviceBoundKeys.contains(k) || kDeviceBoundPrefixes.any(k.startsWith);

/// The six preferences keyed by track id (F-306): they belong to one database.
const kIdKeyedKeys = [
  PrefKeys.manualRomanization,
  PrefKeys.handWrittenLyrics,
  PrefKeys.unsyncedLyrics,
  PrefKeys.reviewDismissed,
  PrefKeys.reviewChecked,
  PrefKeys.notDuplicates,
];

/// The settings that travel in «Sincronizza» (the specs are in `settings_sync.dart`): none is device-bound.
const kSyncedKeys = {
  PrefKeys.theme,
  PrefKeys.accent,
  PrefKeys.fontScale,
  PrefKeys.compactMode,
  PrefKeys.reducedMotion,
  PrefKeys.spinCover,
  PrefKeys.language,
  PrefKeys.autoEnrich,
  PrefKeys.autoLyrics,
  PrefKeys.deezerMeta,
  PrefKeys.creditsDetails,
  PrefKeys.romanization,
  PrefKeys.autoCuriosities,
  PrefKeys.showUndoSnackbar,
  PrefKeys.normalizeVolume,
  PrefKeys.librarySort,
  PrefKeys.librarySortAscending,
  PrefKeys.listSorts,
  PrefKeys.downloadFormat,
  PrefKeys.downloadQuality,
  PrefKeys.streamQuality,
  PrefKeys.importSureThreshold,
  PrefKeys.importReviewThreshold,
  PrefKeys.playbackSpeed,
  PrefKeys.showKaraoke,
  PrefKeys.transition,
  PrefKeys.crossfadeSeconds,
  PrefKeys.crossfadePlainInAlbum,
  PrefKeys.shufflePlusEvery,
};

/// Keys of removed features (phase 182): removed from the preferences at every start and after a restore,
/// so an old backup cannot bring them back. Never put a live key here.
const kRetiredSettingKeys = <String>{
  PrefKeys.daylistMoodTable, // 282.1: the genre -> mood table
  PrefKeys.shazamAutoDownload, // 182.2: «Scarica i brani da Shazam»
  PrefKeys.exportifyRemindDays, PrefKeys.exportifySnoozeUntil, PrefKeys.exportifyOpenedAt, // 182.3: the Exportify reminder
  PrefKeys.prefetchOnMobile, PrefKeys.enrichOnMetered, PrefKeys.shufflePlusUnmeteredOnly, PrefKeys.releasesUnmeteredOnly, // 185.1: became `mobileData.*`
  ...kIdKeyedKeys, // 189.4: live in the database; `LegacyIdPrefsImport` copies then removes them, they are never exported
};
