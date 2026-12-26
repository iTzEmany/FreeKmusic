import 'dart:collection';
import 'dart:convert';

import '../../core/app_log.dart';
import '../repositories/library_entries.dart';
import '../sort_spec.dart';
import 'app_settings.dart';

/// The three lists that shared the one `librarySort` up to 1.9.2.
const kLibrarySortScreens = [ListScreen.playlists, ListScreen.albums, ListScreen.artists];

/// Beside the entries of the map: the old pair they were written with. A pair that differs since was changed
/// by a 1.9.2 (which keeps the map as it found it), so it wins over the three of the Library. Never sent.
const kListSortPairMark = 'librarySort';

/// Longer received texts are refused (every known screen fits in under 500).
const _maxWireLength = 4000;

/// The screen whose order a Library tab uses; the mixed list follows the playlists.
ListScreen libraryScreenOf(LibraryKind? kind) => switch (kind) {
  LibraryKind.album => ListScreen.albums,
  LibraryKind.artist => ListScreen.artists,
  LibraryKind.playlist || null => ListScreen.playlists,
};

/// The saved entry of [screen]; null when missing or not known here.
SortSpec? storedListSort(Map<String, String> sorts, ListScreen screen) {
  final spec = SortSpec.parse(sorts[screen.name]);
  return spec != null && screen.keys.contains(spec.key) ? spec : null;
}

String _pairMark(String sort, bool? ascending) => '$sort|$ascending';

/// The entries of [s] that still hold.
Map<String, String> _current(AppSettings s) {
  final mark = s.listSorts[kListSortPairMark];
  return mark == null || mark == _pairMark(s.librarySort, s.librarySortAscending)
      ? s.listSorts
      : withoutLibrarySorts(s.listSorts);
}

/// The order [screen] shows with [s]. Never writes.
SortSpec listSortOf(AppSettings s, ListScreen screen) =>
    storedListSort(_current(s), screen) ??
    switch (screen) {
      ListScreen.playlists || ListScreen.albums || ListScreen.artists => _librarySortOf(s, screen),
      ListScreen.genres => const SortSpec(SortKey.trackCount, false),
      ListScreen.followed || ListScreen.podcasts => SortSpec.title,
      ListScreen.tracks ||
      ListScreen.downloaded ||
      ListScreen.genre ||
      ListScreen.favorites ||
      ListScreen.radios => SortSpec.personal,
    };

/// The old pair read for one of the three; a criterion it lacks shows as name A-Z, as up to 1.9.2.
SortSpec _librarySortOf(AppSettings s, ListScreen screen) {
  final key = libraryKeyOf(s.librarySort);
  // The artists sorted by «Artista» were sorted by name, in the saved direction.
  if (screen == ListScreen.artists && key == SortKey.artist) {
    return SortSpec(SortKey.title, s.librarySortAscending ?? true);
  }
  final shown = libraryKeys(screen == ListScreen.artists ? LibraryKind.artist : null);
  if (!shown.contains(key) || !screen.keys.contains(key)) return SortSpec.title;
  return SortSpec(key, s.librarySortAscending ?? key.ascendingByDefault);
}

/// [s] with [chosen] written. When one of the three of the Library is, the others are pinned to what they show
/// (they would move with the old keys), and the old keys take [pair] for a device going back to 1.9.2.
AppSettings _withOrders(AppSettings s, Map<ListScreen, SortSpec> chosen, {SortSpec? pair}) {
  final library = chosen.keys.any(kLibrarySortScreens.contains);
  final sorts = {..._current(s)};
  if (library) {
    // An entry this version cannot read does not count as pinned: it is replaced.
    for (final other in kLibrarySortScreens) {
      if (storedListSort(sorts, other) == null) sorts[other.name] = listSortOf(s, other).encode();
    }
  }
  for (final e in chosen.entries) {
    sorts[e.key.name] = e.value.encode();
  }
  final sort = pair == null ? s.librarySort : librarySortName(pair.key);
  final ascending = pair?.ascending ?? s.librarySortAscending;
  if (library) sorts[kListSortPairMark] = _pairMark(sort, ascending);
  return s.copyWith(listSorts: sorts, librarySort: sort, librarySortAscending: ascending);
}

/// [s] with [spec] chosen for [screen].
AppSettings withListSort(AppSettings s, ListScreen screen, SortSpec spec) => _withOrders(
  s,
  {screen: spec},
  // 1.9.2 does not know «numero di album»: it keeps the last criterion it does.
  pair: kLibrarySortScreens.contains(screen) && spec.key != SortKey.albumCount ? spec : null,
);

/// What travels in a sync: sorted by screen, so equal choices give equal texts. The three of the Library are
/// always there (also when still read from `librarySort`): their presence tells a new device from an old one.
String listSortsText(AppSettings s) {
  final out = SplayTreeMap<String, String>();
  for (final screen in ListScreen.values) {
    final spec = kLibrarySortScreens.contains(screen)
        ? listSortOf(s, screen)
        : storedListSort(s.listSorts, screen);
    if (spec != null) out[screen.name] = spec.encode();
  }
  return jsonEncode(out);
}

/// The saved map as it is (entries not known here included); anything unreadable is empty.
Map<String, String> decodeListSorts(Object? raw) {
  if (raw is! String) return const {};
  try {
    final json = jsonDecode(raw);
    if (json is! Map) return const {};
    return {for (final e in json.entries) if (e.value case final String v) '${e.key}': v};
  } on FormatException catch (e) {
    AppLog.w('listSorts unreadable, ignored', e);
    return const {};
  }
}

/// The usable entries of a received text; anything else is left out, never thrown.
Map<String, String> parseListSorts(Object? text) {
  if (text is! String || text.length > _maxWireLength) return const {};
  final raw = decodeListSorts(text);
  return {
    for (final screen in ListScreen.values)
      if (storedListSort(raw, screen) case final spec?) screen.name: spec.encode(),
  };
}

/// The screens where applying [remote] would change what [local] shows (both wire texts). A screen [remote]
/// does not send stays as it is, so it is no difference.
List<ListScreen> differingListSorts(Object? local, Object? remote) {
  final here = parseListSorts(local), there = parseListSorts(remote);
  return [
    for (final screen in ListScreen.values)
      if (there[screen.name] case final v?)
        if (v != (here[screen.name] ?? listSortOf(const AppSettings(), screen).encode())) screen,
  ];
}

/// The received orders win screen by screen; the others stay. The old pair takes the first of the three that
/// changed (playlists, albums, artists), so that a 1.9.2 met later is offered what was accepted.
AppSettings mergeListSorts(AppSettings s, String text) {
  final received = parseListSorts(text);
  final chosen = {
    for (final screen in ListScreen.values)
      screen: ?storedListSort(received, screen),
  };
  final changed = [
    for (final screen in kLibrarySortScreens)
      if (chosen[screen] case final spec?)
        if (spec != listSortOf(s, screen) && spec.key != SortKey.albumCount) spec,
  ];
  return _withOrders(s, chosen, pair: changed.firstOrNull);
}

/// [sorts] without the three of the Library (nor the pair they were written with): they read the old pair again.
Map<String, String> withoutLibrarySorts(Map<String, String> sorts) => {
  for (final e in sorts.entries)
    if (e.key != kListSortPairMark && !kLibrarySortScreens.any((s) => s.name == e.key)) e.key: e.value,
};

/// «Unisci»: the backup wins screen by screen ([theirs]), the screens it lacks stay. With a pair of its own
/// ([hasPair]) its three of the Library win too, also those it only holds as the pair.
Map<String, String> unitedListSorts(Map<String, String> mine, Map<String, String> theirs, {required bool hasPair}) => {
  ...hasPair ? withoutLibrarySorts(mine) : mine,
  ...theirs,
};
