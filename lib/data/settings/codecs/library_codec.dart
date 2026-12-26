import 'dart:collection';
import 'dart:convert';

import '../../../core/shuffle_mode.dart';
import '../../sort_spec.dart';
import '../app_settings.dart';
import '../list_sorts.dart';
import '../pref_keys.dart';
import 'settings_reader.dart';

/// Library order and view, per-playlist and per-podcast choices, history flags.
abstract final class LibraryCodec {
  static AppSettings read(SettingsReader r, AppSettings a) => a.copyWith(
    librarySort: r.get<String>(PrefKeys.librarySort) ?? 'recent',
    librarySortAscending: r.get<bool>(PrefKeys.librarySortAscending),
    listSorts: _readListSorts(r),
    playlistSorts: r.jsonMap(PrefKeys.playlistSorts, (v) => '$v'),
    podcastEpisodeOrder: r.jsonMap(PrefKeys.podcastEpisodeOrder, (v) => EpisodeOrder.values.asNameMap()[v]),
    playlistShuffles: r.jsonMap(PrefKeys.playlistShuffles, (v) => ShuffleMode.values.asNameMap()[v]),
    smartMixOff: _readSmartMixOff(r),
    // Older versions always saved the key, so only a saved choice counts.
    libraryGrid: r.get<bool>(PrefKeys.libraryGridChosen) == true ? r.get<bool>(PrefKeys.libraryGrid) : null,
    libraryDensity: r.get<int>(PrefKeys.libraryDensity) ?? 1,
    recentSearches: r.get<List<String>>(PrefKeys.recentSearches) ?? const [],
    recentLibrarySearches: (r.get<List<String>>(PrefKeys.recentLibrarySearches) ?? const []).take(10).toList(),
    recordHistory: r.get<bool>(PrefKeys.recordHistory) ?? true,
    suggestContinueHere: r.get<bool>(PrefKeys.suggestContinueHere) ?? true,
  );

  /// Every text entry is kept; one this version cannot use is logged once and ignored by the readers.
  static Map<String, String> _readListSorts(SettingsReader r) {
    final sorts = r.jsonMap(PrefKeys.listSorts, (v) => v is String ? v : null);
    for (final e in sorts.entries) {
      if (e.key == kListSortPairMark) continue;
      final screen = ListScreen.values.asNameMap()[e.key];
      if (screen == null || storedListSort(sorts, screen) == null) {
        r.warnOnce('${PrefKeys.listSorts}.${e.key}', '${PrefKeys.listSorts}: ${e.key}=${e.value} not known here, ignored');
      }
    }
    return sorts;
  }

  static Set<int> _readSmartMixOff(SettingsReader r) {
    final raw = r.peek(PrefKeys.smartMixOff);
    if (raw is! List) return const {};
    return {for (final v in raw) ?int.tryParse('$v')};
  }

  static Map<String, Object?> encode(AppSettings s) => {
    PrefKeys.librarySort: s.librarySort,
    PrefKeys.librarySortAscending: s.librarySortAscending,
    PrefKeys.listSorts: s.listSorts.isEmpty ? null : jsonEncode(SplayTreeMap.of(s.listSorts)),
    PrefKeys.playlistSorts: jsonEncode(s.playlistSorts),
    PrefKeys.podcastEpisodeOrder: jsonEncode({for (final e in s.podcastEpisodeOrder.entries) e.key: e.value.name}),
    PrefKeys.playlistShuffles: jsonEncode({for (final e in s.playlistShuffles.entries) e.key: e.value.name}),
    PrefKeys.smartMixOff: [for (final i in s.smartMixOff.toList()..sort()) '$i'],
    PrefKeys.libraryGrid: s.libraryGrid,
    PrefKeys.libraryGridChosen: s.libraryGrid == null ? null : true,
    PrefKeys.libraryDensity: s.libraryDensity,
    PrefKeys.recentSearches: s.recentSearches,
    PrefKeys.recentLibrarySearches: s.recentLibrarySearches,
    PrefKeys.recordHistory: s.recordHistory,
    PrefKeys.suggestContinueHere: s.suggestContinueHere,
  };
}
