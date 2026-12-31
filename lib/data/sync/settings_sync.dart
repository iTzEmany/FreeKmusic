import 'dart:convert';

import '../repositories/library_entries.dart' show libraryKeyOf, libraryKeys, librarySortName;
import '../settings/list_sorts.dart';
import '../settings/pref_keys.dart';
import '../settings/settings_store.dart';
import '../../core/app_log.dart';
import '../../core/match_thresholds.dart';
import '../../core/theme/wallpaper_theme.dart' show kWallpaperTheme;
import '../../core/online/download_choice.dart';
import '../../core/audio/audio_prefs.dart' show TransitionMode;
import '../../core/online/yt_types.dart' show AudioQuality, DownloadFormat;
/// One setting that may travel: how to read it, write it and tell a valid value from a hostile one.
class _Spec {
  const _Spec(this.read, this.write, this.valid);

  final Object? Function(AppSettings) read;
  final AppSettings Function(AppSettings, Object) write;
  final bool Function(Object) valid;
}

_Spec _flag(
  bool? Function(AppSettings) read,
  AppSettings Function(AppSettings, bool) write,
) => _Spec(read, (s, v) => write(s, v as bool), (v) => v is bool);

_Spec _choice(
  String Function(AppSettings) read,
  AppSettings Function(AppSettings, String) write,
  Iterable<String> names,
) {
  final ok = names.toSet();
  return _Spec(
    read,
    (s, v) => write(s, v as String),
    (v) => v is String && ok.contains(v),
  );
}

_Spec _real(
  double Function(AppSettings) read,
  AppSettings Function(AppSettings, double) write,
  double lo,
  double hi,
) => _Spec(
  read,
  (s, v) => write(s, (v as num).toDouble()),
  (v) => v is num && v.isFinite && v >= lo && v <= hi,
);

_Spec _whole(
  int Function(AppSettings) read,
  AppSettings Function(AppSettings, int) write,
  int lo,
  int hi,
) => _Spec(
  read,
  (s, v) => write(s, v as int),
  (v) => v is int && v >= lo && v <= hi,
);

/// The settings that do not depend on this device, by key (the key of `SettingsStore`): the only ones a sync
/// reads or writes. Left out on purpose (a test lists every key of the store and makes a new one decide):
/// folders and paths (`downloadLocation`, `backupFolder`, `autoBackup`), the device name and id, the trusted devices
/// and the Jam keys and secrets, `receiveFromLan`, `importDownloadToo.*`, hardware and network (`jamLatencyMs`,
/// `blurredChrome`, `pauseOnZeroVolume`, the equalizer, `karaokeOn`/`karaokeLevel`, `streamCacheMb`,
/// `downloadParallel`, `downloadRateLimitKBps`, `mobileData` and `mobileData.*`),
/// the storage mode, the files written to (`writeTagsToFiles`, `tagsAlsoInFile`, `writeTagsAfterDownload`), the
/// launcher icon, the layout (`libraryGrid`), `playerBars` (its default differs between phone and computer, D-1549), places (`radioCountry`, `radioRegion`, `chartCountry`, `podcastChartCountry`, `radioOnlyCountry`),
/// ids of this library (`playlistSorts`, `playlistShuffles`, `smartMixOff`) and the state of this install (`onboardingFinished`, `ytNoticeSeen`,
/// `recentSearches`, `recentLibrarySearches`, `recordHistory`), the Offline area (`offlineAuto`, `offlineLists`, `offlineCapMb`, `offlinePlaylists`, `offlineBatteryNoticeSeen`:
/// storage and battery, each device decides, D-790), and `acoustId` (it sends audio fingerprints to an outside service: each device decides). A custom theme (`custom:…`) or «Sfondo del PC» is not a valid `theme` value: its colours stay here.
final Map<String, _Spec> _synced = {
  PrefKeys.theme: _choice((s) => s.theme, (s, v) => s.copyWith(theme: v), const [
    'notte',
    'oled',
    'chiaro',
    'system',
  ]),
  PrefKeys.accent: _choice((s) => s.accent, (s, v) => s.copyWith(accent: v), const [
    'viola',
    'blu',
    'acqua',
    'verde',
    'ambra',
    'arancio',
    'rosa',
    'rosso',
  ]),
  // The three sizes the settings page offers.
  PrefKeys.fontScale: _Spec(
    (s) => s.fontScale,
    (s, v) => s.copyWith(fontScale: (v as num).toDouble()),
    (v) => v is num && const [0.9, 1.0, 1.15].contains(v.toDouble()),
  ),
  PrefKeys.compactMode: _flag(
    (s) => s.compactMode,
    (s, v) => s.copyWith(compactMode: v),
  ),
  PrefKeys.reducedMotion: _flag(
    (s) => s.reducedMotion,
    (s, v) => s.copyWith(reducedMotion: v),
  ),
  PrefKeys.spinCover: _flag((s) => s.spinCover, (s, v) => s.copyWith(spinCover: v)),
  PrefKeys.language: _choice(
    (s) => s.language,
    (s, v) => s.copyWith(language: v),
    const ['de', 'en', 'es', 'fr', 'it', 'pt'],
  ),
  PrefKeys.autoEnrich: _flag((s) => s.autoEnrich, (s, v) => s.copyWith(autoEnrich: v)),
  PrefKeys.autoLyrics: _flag((s) => s.autoLyrics, (s, v) => s.copyWith(autoLyrics: v)),
  PrefKeys.deezerMeta: _flag((s) => s.deezerMeta, (s, v) => s.copyWith(deezerMeta: v)),
  PrefKeys.creditsDetails: _flag(
    (s) => s.creditsDetails,
    (s, v) => s.copyWith(creditsDetails: v),
  ),
  PrefKeys.romanization: _flag(
    (s) => s.romanization,
    (s, v) => s.copyWith(romanization: v),
  ),
  PrefKeys.autoCuriosities: _flag(
    (s) => s.autoCuriosities,
    (s, v) => s.copyWith(autoCuriosities: v),
  ),
  PrefKeys.showUndoSnackbar: _flag(
    (s) => s.showUndoSnackbar,
    (s, v) => s.copyWith(showUndoSnackbar: v),
  ),
  PrefKeys.normalizeVolume: _flag(
    (s) => s.normalizeVolume,
    (s, v) => s.copyWith(normalizeVolume: v),
  ),
  PrefKeys.librarySort: _choice(
    (s) => s.librarySort,
    // Only an old device's pair is ever applied: it counts for the three lists (see [planSettings]).
    (s, v) => s.copyWith(librarySort: v, listSorts: withoutLibrarySorts(s.listSorts)),
    [for (final k in libraryKeys()) librarySortName(k)],
  ),
  // Null here (the criterion's own direction) is not sent, so the other device keeps its choice.
  PrefKeys.librarySortAscending: _flag(
    (s) => s.librarySortAscending,
    (s, v) => s.copyWith(librarySortAscending: v, listSorts: withoutLibrarySorts(s.listSorts)),
  ),
  // The per-screen orders as one text; applying merges it screen by screen.
  PrefKeys.listSorts: _Spec(
    listSortsText,
    (s, v) => mergeListSorts(s, v as String),
    (v) => parseListSorts(v).isNotEmpty,
  ),
  PrefKeys.downloadFormat: _choice(
    (s) => s.downloadFormat.name,
    (s, v) => s.copyWith(downloadFormat: DownloadFormat.values.byName(v)),
    [for (final v in DownloadFormat.values) v.name],
  ),
  PrefKeys.downloadQuality: _choice(
    (s) => s.downloadQuality.name,
    (s, v) => s.copyWith(downloadQuality: AudioQuality.values.byName(v)),
    [for (final v in AudioQuality.values) v.name],
  ),
  PrefKeys.streamQuality: _choice(
    (s) => s.streamQuality.name,
    (s, v) => s.copyWith(streamQuality: AudioQuality.values.byName(v)),
    [for (final v in AudioQuality.values) v.name],
  ),
  PrefKeys.importSureThreshold: _real(
    (s) => s.importThresholds.sure,
    (s, v) => s.copyWith(importThresholds: MatchThresholds(sure: v, review: s.importThresholds.review)),
    0,
    1,
  ),
  PrefKeys.importReviewThreshold: _real(
    (s) => s.importThresholds.review,
    (s, v) => s.copyWith(importThresholds: MatchThresholds(sure: s.importThresholds.sure, review: v)),
    0,
    1,
  ),
  PrefKeys.playbackSpeed: _real(
    (s) => s.playbackSpeed,
    (s, v) => s.copyWith(playbackSpeed: v),
    0.5,
    2,
  ),
  PrefKeys.showKaraoke: _flag(
    (s) => s.showKaraoke,
    (s, v) => s.copyWith(showKaraoke: v),
  ),
  PrefKeys.transition: _choice(
    (s) => s.transition.name,
    (s, v) => s.copyWith(transition: TransitionMode.values.byName(v)),
    [for (final v in TransitionMode.values) v.name],
  ),
  PrefKeys.crossfadeSeconds: _whole(
    (s) => s.crossfadeSeconds,
    (s, v) => s.copyWith(crossfadeSeconds: v),
    2,
    12,
  ),
  PrefKeys.crossfadePlainInAlbum: _flag(
    (s) => s.crossfadePlainInAlbum,
    (s, v) => s.copyWith(crossfadePlainInAlbum: v),
  ),
  PrefKeys.shufflePlusEvery: _whole(
    (s) => s.shufflePlusEvery,
    (s, v) => s.copyWith(shufflePlusEvery: v),
    3,
    10,
  ),
};

/// The keys that may travel.
Set<String> get syncedSettingKeys => _synced.keys.toSet();

/// What `GET /sync/collections` sends under `settings`: the allowed settings of [s] by key (JSON values: bool, number, string).
Map<String, Object> syncedSettings(AppSettings s) => {
  for (final e in _synced.entries)
    // A custom or wallpaper theme stays here: it is not sent, and [planSettings] reads its absence as «keep mine».
    if (e.value.read(s) case final Object v when !(e.key == PrefKeys.theme && _isLocalTheme(v))) e.key: v,
};

bool _isLocalTheme(Object theme) =>
    theme == kWallpaperTheme || (theme is String && theme.startsWith('custom:'));

const _sure = PrefKeys.importSureThreshold, _review = PrefKeys.importReviewThreshold;

/// A pair the settings would not keep as it is (review above sure, out of the limits, under the gap) is
/// dropped whole: it is never applied in part. Null = the other half is not known here.
bool _incoherent(num? sure, num? review) =>
    sure != null && review != null && !MatchThresholds(sure: sure.toDouble(), review: review.toDouble()).isLegal;

const _librarySortKeys = [PrefKeys.librarySort, PrefKeys.librarySortAscending];

const _downloadKeys = [PrefKeys.downloadFormat, PrefKeys.downloadQuality];

/// What came from the other device, cut to the allowed keys with valid values: anything else is dropped.
/// The two download keys are one choice: one of them unknown here drops both.
Map<String, Object> parseSyncedSettings(Object? json) {
  if (json is! Map) return {};
  final ok = <String, Object>{
    for (final e in json.entries)
      if (e.key is String &&
          e.value != null &&
          (_synced[e.key]?.valid(e.value as Object) ?? false))
        e.key as String: e.value as Object,
  };
  final sorts = json[PrefKeys.listSorts];
  if (sorts != null && (ok[PrefKeys.listSorts] == null || parseListSorts(sorts).length != _entries(sorts))) {
    AppLog.w('sync: list orders not known here left out');
  }
  if (_downloadKeys.any((k) => json.containsKey(k) && !ok.containsKey(k))) {
    _downloadKeys.forEach(ok.remove);
  }
  return ok;
}

int _entries(Object text) {
  try {
    final m = jsonDecode('$text');
    return m is Map ? m.length : 0;
  } on FormatException {
    return 0;
  }
}

/// A setting the other device has otherwise than this one.
class SettingChange {
  const SettingChange(this.key, this.local, this.remote);

  final String key;

  /// The value here (null when the setting has none, e.g. the sort direction), and the other device's.
  final Object? local;
  final Object remote;
}

/// Both sides hold a pair that reads as the same «Qualità dei download»: nothing to choose.
bool _sameDownloadChoice(Map<String, Object> local, Map<String, Object> remote) {
  DownloadChoice? read(Map<String, Object> m) {
    final format = DownloadFormat.values.asNameMap()[m[PrefKeys.downloadFormat]];
    final quality = AudioQuality.values.asNameMap()[m[PrefKeys.downloadQuality]];
    return format == null || quality == null ? null : DownloadChoice.of(format, quality);
  }

  final here = read(local);
  return here != null && here == read({...local, ...remote});
}

/// The two changes of an old pair, both with a value: a direction not sent means the criterion's own. Empty
/// when the two pairs show the same; null when [remote] has no pair.
List<SettingChange>? _oldPairChanges(Map<String, Object> local, Map<String, Object> remote) {
  final theirs = remote[PrefKeys.librarySort];
  if (theirs is! String || _synced[PrefKeys.librarySort]?.valid(theirs) != true) return null;
  final mine = local[PrefKeys.librarySort] ?? const AppSettings().librarySort;
  bool direction(Map<String, Object> m, Object sort) => switch (m[PrefKeys.librarySortAscending]) {
    final bool v => v,
    _ => libraryKeyOf('$sort').ascendingByDefault,
  };
  final here = direction(local, mine), there = direction(remote, theirs);
  if (libraryKeyOf('$mine') == libraryKeyOf(theirs) && here == there) return const [];
  return [
    SettingChange(PrefKeys.librarySort, mine, theirs),
    SettingChange(PrefKeys.librarySortAscending, here, there),
  ];
}

/// Every allowed setting whose value differs. Settings have no date, so nothing wins: the user chooses which
/// changes to apply ([applySettings]).
List<SettingChange> planSettings(
  Map<String, Object> local,
  Map<String, Object> remote,
) {
  final skipThresholds = _incoherent(
    (remote[_sure] ?? local[_sure]) as num?,
    (remote[_review] ?? local[_review]) as num?,
  );
  final skipDownload = _sameDownloadChoice(local, remote);
  // A device that sends its orders by screen speaks through them: its old pair is neither shown nor applied.
  final hasSorts = parseListSorts(remote[PrefKeys.listSorts]).isNotEmpty;
  // A 1.9.x sends its pair alone: one choice for the three lists, so both keys or neither.
  final oldPair = hasSorts ? null : _oldPairChanges(local, remote);
  bool hidden(String key, Object value) =>
      ((hasSorts || oldPair != null) && _librarySortKeys.contains(key)) ||
      // The texts differ too when this device only has screens the other one does not send.
      (key == PrefKeys.listSorts && differingListSorts(local[key], value).isEmpty);
  return [
    ...?oldPair,
    for (final e in remote.entries)
      if (_synced[e.key]?.valid(e.value) ?? false)
        if (local[e.key] != e.value && !hidden(e.key, e.value) && !(skipDownload && _downloadKeys.contains(e.key)))
          if (!(skipThresholds && (e.key == _sure || e.key == _review)))
            if (!(e.key == PrefKeys.theme && !local.containsKey(PrefKeys.theme)))
              SettingChange(e.key, local[e.key], e.value),
  ];
}

/// [base] with [changes] applied; a key out of the list, or a value that is not valid, is ignored.
AppSettings applySettings(AppSettings base, Iterable<SettingChange> changes) {
  final ok = [
    for (final c in changes)
      if (_synced[c.key]?.valid(c.remote) == true && !(c.key == PrefKeys.theme && _isLocalTheme(base.theme))) c,
  ];
  // Checked on the received pair: `copyWith` would pull an incoherent one together instead of dropping it.
  num pick(String key, num mine) => ok.where((c) => c.key == key).map((c) => c.remote as num).lastOrNull ?? mine;
  final keepThresholds = _incoherent(pick(_sure, base.importThresholds.sure), pick(_review, base.importThresholds.review));
  var s = base;
  for (final c in ok) {
    if (keepThresholds && (c.key == _sure || c.key == _review)) continue;
    s = _synced[c.key]!.write(s, c.remote);
  }
  return s;
}
