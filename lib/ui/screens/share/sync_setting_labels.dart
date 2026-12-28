import 'package:intl/intl.dart';

import '../../../data/sort_spec.dart';
import '../../../data/settings/list_sorts.dart';
import '../../../data/repositories/library_entries.dart' show libraryKeys, librarySortName;
import '../../../l10n/app_localizations.dart';
import '../../../core/audio/audio_prefs.dart' show TransitionMode;
import '../../../core/online/download_choice.dart';
import '../../../core/online/yt_types.dart' show AudioQuality, DownloadFormat;
import '../../../core/theme/palette.dart';
import '../settings/accent_picker.dart';
import '../settings/download_settings_tiles.dart';
import '../settings/quality_tiles.dart';
import '../settings/settings_group.dart' show languageName;
import '../settings/transition_settings_tiles.dart';

/// The label each synced setting has in the Settings pages, by store key (a test checks every synced key is here).
final Map<String, String Function(AppLocalizations)> syncSettingLabels = {
  'theme': (l) => l.settingsTheme,
  'accent': (l) => l.settingsAccent,
  'fontScale': (l) => l.settingsTextSize,
  'compactMode': (l) => l.settingsCompact,
  'reducedMotion': (l) => l.settingsReducedMotion,
  'spinCover': (l) => l.settingsSpinCover,
  'playerBars': (l) => l.settingsPlayerBars,
  'language': (l) => l.settingsLanguage,
  'autoEnrich': (l) => l.autoEnrich,
  'autoLyrics': (l) => l.autoLyrics,
  'deezerMeta': (l) => l.deezerMeta,
  'creditsDetails': (l) => l.creditsDetails,
  'romanization': (l) => l.romanization,
  'autoCuriosities': (l) => l.autoCuriosities,
  'showUndoSnackbar': (l) => l.syncSettingUndo,
  'normalizeVolume': (l) => l.normalizeVolume,
  'librarySort': (l) => l.sortBy,
  'librarySortAscending': (l) => l.syncSettingSortDirection,
  'listSorts': (l) => l.syncSettingListSorts,
  'downloadFormat': (l) => l.qualityDownload,
  'downloadQuality': (l) => l.qualityDownload,
  'streamQuality': (l) => l.qualityStream,
  'importSureThreshold': (l) => l.importSureThreshold,
  'importReviewThreshold': (l) => l.importReviewThreshold,
  'playbackSpeed': (l) => l.playbackSpeed,
  'showKaraoke': (l) => l.showKaraoke,
  'transition': (l) => l.transitionMode,
  'crossfadeSeconds': (l) => l.syncSettingCrossfade,
  'crossfadePlainInAlbum': (l) => l.crossfadePlainInAlbum,
  'shufflePlusEvery': (l) => l.syncSettingShuffleEvery,
};

/// A synced setting's name as the Settings pages say it; an unknown key is shown as it is.
String syncSettingLabel(AppLocalizations l, String key) =>
    syncSettingLabels[key]?.call(l) ?? key;

/// The list orders are a map: the row names the screens that would change instead of two values.
String syncListSortsValue(AppLocalizations l, Object? local, Object remote) => [
  for (final screen in differingListSorts(local, remote))
    switch (screen) {
      ListScreen.playlists => l.navPlaylists,
      ListScreen.albums => l.albums,
      ListScreen.artists => l.artists,
      ListScreen.tracks => l.tracks,
      ListScreen.downloaded => l.downloadedNoPlaylist,
      ListScreen.genre => l.fieldGenre,
      ListScreen.artistTracks => l.syncSortArtistTracks,
      ListScreen.favorites => l.navFavorites,
      ListScreen.followed => l.releasesFollowedLibrary,
      ListScreen.genres => l.genresTitle,
      ListScreen.podcasts => l.podcastsTitle,
      ListScreen.likedEpisodes => l.podcastLikedTitle,
      ListScreen.radios => l.radioTitle,
    },
].join(', ');

/// F-1627: the download keys are one choice, read from the two of them (stored names).
String syncDownloadLabel(AppLocalizations l, Object format, Object quality) => downloadChoiceLabel(
  l,
  DownloadChoice.of(DownloadFormat.values.byName('$format'), AudioQuality.values.byName('$quality')),
);

/// A synced setting's value as the Settings pages show it: on/off, the choice's label, numbers in the user's language.
String syncSettingValue(AppLocalizations l, String key, Object? v) {
  if (v == null) return '—';
  if (key == 'librarySortAscending' && v is bool) {
    return v ? l.sortAscending : l.sortDescending;
  }
  if (v is bool) return v ? l.syncOn : l.syncOff;
  final n = v is num ? v.toDouble() : null;
  String fmt(String pattern) => NumberFormat(pattern, l.localeName).format(v);
  return switch (key) {
    'theme' => switch ('$v' == kSystemTheme ? null : appThemeIdFromName('$v')) {
      null => l.themeSystem,
      AppThemeId.notte => l.themeNotte,
      AppThemeId.oled => l.themeOled,
      AppThemeId.chiaro => l.themeChiaro,
    },
    'accent' => accentLabel(l, accentFromName('$v')),
    'language' => languageName('$v'),
    'fontScale' => switch (n) {
      0.9 => l.textSmall,
      1.0 => l.textNormal,
      1.15 => l.textLarge,
      _ => '$v',
    },
    'librarySort' => switch (libraryKeys().where((k) => librarySortName(k) == '$v').firstOrNull) {
      SortKey.recent => l.sortRecent,
      SortKey.added => l.sortAddedRecently,
      SortKey.title => l.sortTitleAToZ,
      SortKey.artist => l.sortArtist,
      SortKey.year => l.sortYear,
      SortKey.plays => l.sortMostPlayed,
      SortKey.duration => l.sortDuration,
      SortKey.trackCount => l.sortTrackCount,
      _ => '$v',
    },
    'downloadQuality' || 'streamQuality' => switch (AudioQuality.values
        .asNameMap()['$v']) {
      final q? => audioQualityLabel(l, q),
      null => '$v',
    },
    'transition' => switch (TransitionMode.values.asNameMap()['$v']) {
      final m? => transitionLabel(l, m),
      null => '$v',
    },
    'importSureThreshold' ||
    'importReviewThreshold' when n != null => '${(n * 100).round()}%',
    'playbackSpeed' when n != null => '${fmt('0.##')}×',
    'crossfadeSeconds' => '$v s',
    _ => '$v',
  };
}
