import '../../core/platform.dart';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_log.dart';
import '../../core/constants.dart' show kEnableYoutube;
import '../../core/daylist/daylist_slots.dart';
import '../repositories/track_identity.dart' show kRecogVersion;
import '../../core/shuffle_mode.dart';
import 'app_settings.dart';
import 'codecs/app_settings_codec.dart';
import 'codecs/settings_reader.dart';
import 'key_value_store.dart';
import 'playback_session.dart';
import 'playback_session_store.dart';
import '../../core/online/yt_types.dart' show AudioQuality, DownloadFormat;
import 'pref_keys.dart';

export 'playback_session.dart' show SavedPlayback;

export 'app_settings.dart';
export 'codecs/window_codec.dart' show closeToTrayDefault;
export 'mobile_data_migration.dart';


const enrichMarkKey = PrefKeys.enrichMark;
const enrichCurioMarkKey = PrefKeys.enrichCurioMark;

/// Tracks whose synced lyrics are switched off (track ids, D-472).
const unsyncedLyricsKey = PrefKeys.unsyncedLyrics;

/// Tracks whose lyrics the user typed in the editor (track ids, D-475).
const handWrittenLyricsKey = PrefKeys.handWrittenLyrics;

/// Transliterations typed by hand, as JSON `{"trackId": "text"}` (D-475).
const manualRomanizationKey = PrefKeys.manualRomanization;

/// Daylist slots. Not device-bound: they travel in the backup's settings.json.
const daylistSlotsKey = PrefKeys.daylistSlots;
const recogPassAfterKey = PrefKeys.recogPassAfter;
const recogPassDoneKey = PrefKeys.recogPassDone;
const genreRereadAfterKey = PrefKeys.genreRereadAfter, genreRereadDoneKey = PrefKeys.genreRereadDone;

/// D-665 one-off step done on this device (device-bound: a restored backup neither repeats nor blocks it).
const storageModeD665Key = PrefKeys.storageModeD665;

/// D-1549 one-off step done on this device (device-bound, like [storageModeD665Key]).
const playerBarsD1549Key = PrefKeys.playerBarsD1549;

/// «Chiudi nella barra di sistema» (D-729). Device-bound: a restore must not hide the window of a PC without a tray.
const closeToTrayKey = PrefKeys.closeToTray;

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
  SettingsStore(SharedPreferences prefs) : this.withStore(SharedPreferencesStore(prefs));
  SettingsStore.withStore(this._prefs) : _r = SettingsReader(_prefs);

  final SettingsReader _r;

  Object? _raw(String key) => _r.raw(key);
  T? _get<T>(String key) => _r.get<T>(key);

  String? readSavedOnlinePlaylist(String sourceUrl) => _get<String>('$savedOnlinePlaylistPrefix$sourceUrl');

  Future<void> writeSavedOnlinePlaylist(String sourceUrl, String uuid) =>
      _prefs.setString('$savedOnlinePlaylistPrefix$sourceUrl', uuid);

  final KeyValueStore _prefs;
  static Future<SettingsStore> open() async => SettingsStore.withStore(await SharedPreferencesStore.open());

  /// D-665, once per device: an install from before streaming-first has `device` stored by [writeSettings];
  /// it moves to `stream`. Only the preference changes: no file is touched, nothing is downloaded.
  Future<void> migrateStorageModeD665() async {
    if (!kEnableYoutube || _get<bool>(storageModeD665Key) == true) return;
    await _prefs.setString(PrefKeys.storageMode, StorageMode.stream.name);
    await _prefs.setBool(storageModeD665Key, true);
  }

  /// D-1549, once per computer: the first save stored `playerBars` false when off was the default; turns it on.
  Future<void> migratePlayerBarsD1549() async {
    if (!isDesktop || _get<bool>(playerBarsD1549Key) == true) return;
    await _prefs.setBool(PrefKeys.playerBars, true);
    await _prefs.setBool(playerBarsD1549Key, true);
  }

  AppSettings readSettings() => AppSettingsCodec.read(_r);

  /// Saves [s] by writing only the keys whose value differs from [old] (default: what is stored now, so a
  /// stale copy of the settings in memory never decides what is written, F-202). False: a key was refused.
  Future<bool> writeSettings(AppSettings s, {AppSettings? old}) => _write(s, old ?? readSettings());

  /// F-1627: a pick stores both keys itself: over an unknown stored value the pair reads the same
  /// as before the pick, and a save by difference would write nothing.
  Future<bool> writeDownloadPair(DownloadFormat format, AudioQuality quality) async => (await Future.wait([
    _put(PrefKeys.downloadFormat, format.name),
    _put(PrefKeys.downloadQuality, quality.name),
  ])).every((ok) => ok);

  /// Writes every key of [s]: for a state with nothing stored to compare with (the fixtures of the settings tests).
  Future<bool> writeAllSettings(AppSettings s) => _write(s, null);

  Future<bool> _write(AppSettings s, AppSettings? old) async {
    var ok = true; final was = old == null ? null : AppSettingsCodec.encode(old);
    final now = AppSettingsCodec.encode(s);
    // The two download keys are one choice: a change to either stores both.
    const pair = [PrefKeys.downloadFormat, PrefKeys.downloadQuality];
    final pairChanged = was != null && pair.any((k) => was[k] != now[k]);
    for (final e in now.entries) {
      // Also an absent or wrong-typed key: the first save stores every setting (as 1.9.0 did, so a backup
      // carries them all) and heals a damaged value.
      if (was == null || (pairChanged && pair.contains(e.key)) || !_same(was[e.key], e.value) || !_stored(e.key, e.value)) {
        if (!await _put(e.key, _keepUnknown(e.key, e.value))) ok = false;
      }
    }
    // The old «downloadOriginal» switch is gone: removed once, with the first save after the update.
    if (old == null || _prefs.get(PrefKeys.downloadOriginal) != null) await _prefs.remove(PrefKeys.downloadOriginal); return ok;
  }

  /// [v] is stored under [key] with its own type (null: nothing is stored).
  bool _stored(String key, Object? v) {
    final raw = _raw(key);
    return switch (v) {
      null => raw == null,
      String _ => raw is String,
      bool _ => raw is bool,
      int _ => raw is int,
      double _ => raw is double,
      List<String> _ => raw is List<String>,
      _ => false,
    };
  }

  /// A value of an enum this version does not know (saved by a newer one) is not in [AppSettings]: it is
  /// carried over from what is stored, so a downgrade and a save lose nothing.
  Object? _keepUnknown(String key, Object? v) {
    final raw = _raw(key);
    final known = switch (key) {
      PrefKeys.playlistShuffles => ShuffleMode.values.asNameMap().keys,
      PrefKeys.podcastEpisodeOrder => EpisodeOrder.values.asNameMap().keys,
      PrefKeys.offlineLists => OfflineList.values.asNameMap().keys,
      _ => null,
    };
    if (known == null) return v;
    try {
      if (v is List<String> && raw is List<String>) return [...v, for (final n in raw) if (!known.contains(n)) n];
      if (v is String && raw is String) {
        final mine = jsonDecode(v) as Map, was = jsonDecode(raw) as Map;
        return jsonEncode({...mine, for (final e in was.entries) if (!mine.containsKey(e.key) && !known.contains(e.value)) e.key: e.value});
      }
    } on Object catch (e) {
      AppLog.w('$key: stored value not carried over', e);
    }
    return v;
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

  /// Stable random id of this installation (used to recognise devices).
  Future<String> deviceId() async {
    final existing = _get<String>(PrefKeys.deviceId);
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
  String? readTrustedDevicesRaw() => _get<String>(PrefKeys.trustedDevices);

  Future<void> writeTrustedDevicesRaw(String raw) =>
      _prefs.setString(PrefKeys.trustedDevices, raw);

  /// Remote Jam brokers, JSON `[{host, port, tls}]` (null = the defaults).
  String? readJamBrokersRaw() => _get<String>(PrefKeys.jamBrokers);

  Future<void> writeJamBrokersRaw(String? raw) => raw == null
      ? _prefs.remove(PrefKeys.jamBrokers)
      : _prefs.setString(PrefKeys.jamBrokers, raw);

  /// «Accetta gli amici senza chiedere» of the remote Jam: off unless turned on (R-145).
  bool readJamAutoAcceptFriends() =>
      _get<bool>(PrefKeys.jamAutoAcceptFriends) ?? false;

  Future<void> writeJamAutoAcceptFriends(bool v) =>
      _prefs.setBool(PrefKeys.jamAutoAcceptFriends, v);

  /// «Cerca Jam vicine» (Bluetooth): on, false after a refused permission (R-138).
  bool readJamNearbyScan() => _get<bool>(PrefKeys.jamNearbyScan) ?? true;

  Future<void> writeJamNearbyScan(bool v) => _prefs.setBool(PrefKeys.jamNearbyScan, v);

  /// The Bluetooth permission sheet has been shown once.
  bool readJamBlePermAsked() => _get<bool>(PrefKeys.jamBlePermAsked) ?? false;

  Future<void> writeJamBlePermAsked(bool v) =>
      _prefs.setBool(PrefKeys.jamBlePermAsked, v);

  /// The user's own themes, as written by `CustomThemes.encode`.
  String? readCustomThemesRaw() => _get<String>(PrefKeys.customThemes);

  Future<void> writeCustomThemesRaw(String raw) =>
      _prefs.setString(PrefKeys.customThemes, raw);

  /// «Controlla all'avvio» for new versions: off unless the user turns it on.
  bool readCheckUpdatesOnStart() =>
      _get<bool>(PrefKeys.checkUpdatesOnStart) ?? false;

  Future<void> writeCheckUpdatesOnStart(bool on) =>
      _prefs.setBool(PrefKeys.checkUpdatesOnStart, on);

  /// Day (days since the epoch) of the last check made at start-up.
  int readLastUpdateCheckDay() => _get<int>(PrefKeys.lastUpdateCheckDay) ?? 0;

  Future<void> writeLastUpdateCheckDay(int day) =>
      _prefs.setInt(PrefKeys.lastUpdateCheckDay, day);

  bool get flatpakNoticeShown => _get<bool>(flatpakNoticeShownKey) ?? false;

  Future<void> markFlatpakNoticeShown() => _prefs.setBool(flatpakNoticeShownKey, true);

  bool get moveOfferSeen => _get<bool>(moveOfferSeenKey) ?? false;

  Future<void> markMoveOfferSeen() => _prefs.setBool(moveOfferSeenKey, true);

  String? readWindowBounds() => _get<String>(windowBoundsKey);

  Future<void> writeWindowBounds(String v) => _prefs.setString(windowBoundsKey, v);

  String? readLastSeenVersion() => _get<String>(lastSeenVersionKey);

  Future<void> writeLastSeenVersion(String v) => _prefs.setString(lastSeenVersionKey, v);

  /// Background enrichment bookmark: id of the last track tried (0 = none).
  /// Device-bound, never in a backup.
  /// The last completion run away from the app: when, and the songs it completed (D-1556).
  ({DateTime at, int songs})? get backgroundRun {
    final raw = _get<String>(PrefKeys.enrichBgLast)?.split(',');
    final at = int.tryParse(raw?.first ?? ''), songs = int.tryParse(raw?.last ?? '');
    return at == null || songs == null ? null : (at: DateTime.fromMillisecondsSinceEpoch(at), songs: songs);
  }

  Future<void> writeBackgroundRun(DateTime at, int songs) =>
      _prefs.setString(PrefKeys.enrichBgLast, '${at.millisecondsSinceEpoch},$songs');
  /// Android: «Pausa» on the completion, kept until the app is opened again (D-1556).
  bool get enrichPaused => _get<bool>(PrefKeys.enrichPaused) ?? false;
  Future<void> writeEnrichPaused(bool paused) => _prefs.setBool(PrefKeys.enrichPaused, paused);

  int get enrichMark => _get<int>(enrichMarkKey) ?? 0;
  Future<void> writeEnrichMark(int id) => _prefs.setInt(enrichMarkKey, id);

  /// The bookmark of the curiosities round (D-1551).
  int get enrichCurioMark => _get<int>(enrichCurioMarkKey) ?? 0;
  Future<void> writeEnrichCurioMark(int id) => _prefs.setInt(enrichCurioMarkKey, id);

  /// Recognition re-pass (R-176): the bookmark is kept as `version:id` and only
  /// holds for [kRecogVersion]; [recogPassDone] is the version it finished for.
  /// Device-bound, never in a backup.
  int get recogPassAfter {
    final parts = (_get<String>(recogPassAfterKey) ?? '').split(':');
    return parts.length == 2 && int.tryParse(parts[0]) == kRecogVersion
        ? int.tryParse(parts[1]) ?? 0
        : 0;
  }

  Future<void> writeRecogPassAfter(int id) =>
      _prefs.setString(recogPassAfterKey, '$kRecogVersion:$id');
  int get recogPassDone => _get<int>(recogPassDoneKey) ?? 0;
  Future<void> writeRecogPassDone(int v) => _prefs.setInt(recogPassDoneKey, v);

  /// Genre re-read of the existing library (D-390): the last track done, and the
  /// `kGenreRereadVersion` it finished for. Device-bound (track ids), never in a backup.
  int get genreRereadAfter => _get<int>(genreRereadAfterKey) ?? 0;
  Future<void> writeGenreRereadAfter(int id) =>
      _prefs.setInt(genreRereadAfterKey, id);
  int get genreRereadDone => _get<int>(genreRereadDoneKey) ?? 0;
  Future<void> writeGenreRereadDone(int v) =>
      _prefs.setInt(genreRereadDoneKey, v);

  /// Whether the styles block of a genre page is open (phase 273).
  bool get genreStylesOpen => _get<bool>(PrefKeys.genreStylesOpen) ?? true;
  Future<void> writeGenreStylesOpen(bool open) => _prefs.setBool(PrefKeys.genreStylesOpen, open);

  // New releases of followed artists (phase 34).

  /// «Più ascoltati»: follow the most listened artists automatically (off).
  bool get releasesTopArtists => _get<bool>(PrefKeys.releasesTopArtists) ?? false;
  Future<void> writeReleasesTopArtists(bool on) =>
      _prefs.setBool(PrefKeys.releasesTopArtists, on);

  /// A notification for new releases (Android).
  bool get releasesNotify => _get<bool>(PrefKeys.releasesNotify) ?? true;
  Future<void> writeReleasesNotify(bool on) =>
      _prefs.setBool(PrefKeys.releasesNotify, on);

  /// The general «Usa i dati mobili» alone: podcasts have no exception of their own (F-609).
  bool get podcastsOnMobile => _get<bool>(PrefKeys.mobileData) ?? false;

  /// Daily podcast round in the background (F-609); belongs to this device.
  bool get podcastsBackground => _get<bool>(PrefKeys.podcastsBackground) ?? true;
  Future<void> writePodcastsBackground(bool on) => _prefs.setBool(PrefKeys.podcastsBackground, on);

  /// The `uuid` of the «Da Shazam» playlist, once created.
  String? readShazamPlaylistUuid() => _get<String>(PrefKeys.shazamPlaylistUuid);
  Future<void> writeShazamPlaylistUuid(String uuid) =>
      _prefs.setString(PrefKeys.shazamPlaylistUuid, uuid);

  /// The release round may run on mobile data (general switch or its exception, D-863).
  bool get releasesOnMobile => (_get<bool>(PrefKeys.mobileData) ?? false) || (_get<bool>(PrefKeys.mobileDataReleases) ?? true);

  /// The Home card about «Più ascoltati» was answered (either way).
  bool get releasesTopCardSeen =>
      _get<bool>(PrefKeys.releasesTopCardSeen) ?? false;
  Future<void> writeReleasesTopCardSeen(bool seen) =>
      _prefs.setBool(PrefKeys.releasesTopCardSeen, seen);

  /// Start of the last round, and the earliest time for another after a 429
  /// (epoch ms; null = none).
  int? get releasesLastRunAt => _get<int>(PrefKeys.releasesLastRunAt);
  int? get releasesRetryAt => _get<int>(PrefKeys.releasesRetryAt);
  int? get releasesLastNotifiedAt => _get<int>(PrefKeys.releasesLastNotifiedAt);

  /// Volume the stream cache was opened on at the last start (`''` = internal; null = never recorded).
  String? get streamCacheVolume => _get<String>(PrefKeys.streamCacheVolume);
  Future<void> writeStreamCacheVolume(String v) => _prefs.setString(PrefKeys.streamCacheVolume, v);

  /// Time of the last automatic backup (epoch ms; null = none).
  int? get backupLastAt => _get<int>(PrefKeys.backupLastAt);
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
      (_get<List<String>>(PrefKeys.notDuplicates) ?? const []).toSet();

  /// Tracks the user marked «va bene così» in «Da revisionare» (track ids).
  Set<int> readReviewDismissed() =>
      (_get<List<String>>(PrefKeys.reviewDismissed) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  /// Tracks the second opinion of YouTube Music already looked at, so opening
  /// «Da revisionare» does not ask again (track ids).
  Set<int> readReviewChecked() =>
      (_get<List<String>>(PrefKeys.reviewChecked) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  /// Tracks whose synced lyrics are switched off: the plain text is shown (track ids).
  Set<int> readUnsyncedLyrics() =>
      (_get<List<String>>(unsyncedLyricsKey) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  /// Tracks whose lyrics were typed or pasted in the editor (track ids).
  Set<int> readHandWrittenLyrics() =>
      (_get<List<String>>(handWrittenLyricsKey) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  /// Transliterations typed by hand: track id -> text, one line per lyrics line.
  Map<int, String> readManualRomanizations() {
    try {
      final raw = _get<String>(manualRomanizationKey);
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
      DaylistConfig.fromJsonString(_get<String>(daylistSlotsKey));

  Future<void> writeDaylistConfig(DaylistConfig c) =>
      _prefs.setString(daylistSlotsKey, c.toJsonString());

  /// The key goes, so the backup does not carry the defaults.
  Future<void> resetDaylistSlots() => _prefs.remove(daylistSlotsKey);

  late final _session = PlaybackSessionStore(_r, _prefs);

  SavedPlayback readPlayback() => _session.readPlayback();

  Future<void> writePlayback(SavedPlayback s) => _session.writePlayback(s);

  ({SavedPlayback queue, bool plus})? readJamAside() => _session.readJamAside();

  Future<void> writeJamAside(SavedPlayback q, {required bool plus}) => _session.writeJamAside(q, plus: plus);

  Future<void> clearJamAside() => _session.clearJamAside();

  /// When the last Exportify sync ended (ms since epoch); null if never.
  int? readExportifyLastSyncAt() => _get<int>(PrefKeys.exportifyLastSyncAt);

  Future<void> writeExportifyLastSyncAt(int ms) =>
      _prefs.setInt(PrefKeys.exportifyLastSyncAt, ms);

  /// Right-hand panel of the desktop shell (`SidePanel.name`); none = closed.
  String? readSidePanel() => _get<String>(PrefKeys.sidePanel);

  Future<void> writeSidePanel(String name) => _prefs.setString(PrefKeys.sidePanel, name);

  bool readSidebarCollapsed() => _get<bool>(PrefKeys.sidebarCollapsed) ?? false;

  Future<void> writeSidebarCollapsed(bool on) => _prefs.setBool(PrefKeys.sidebarCollapsed, on);
}
