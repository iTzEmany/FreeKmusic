import 'dart:collection';
import 'dart:convert';

import '../repositories/library_entries.dart';
import '../sort_spec.dart';
import 'app_settings.dart';

/// The three lists that shared the one `librarySort` up to 1.9.2.
const kLibrarySortScreens = [ListScreen.playlists, ListScreen.albums, ListScreen.artists];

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

/// The order [screen] shows with [s]. Never writes.
SortSpec listSortOf(AppSettings s, ListScreen screen) =>
    storedListSort(s.listSorts, screen) ??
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
  final shown = libraryKeys(screen == ListScreen.artists ? LibraryKind.artist : null);
  if (!shown.contains(key) || !screen.keys.contains(key)) return SortSpec.title;
  return SortSpec(key, s.librarySortAscending ?? key.ascendingByDefault);
}

/// [s] with [spec] chosen for [screen]. For the three of the Library the other two are pinned first (they
/// would move with the old keys), and the old keys follow the choice for a device going back to 1.9.2.
AppSettings withListSort(AppSettings s, ListScreen screen, SortSpec spec) {
  final library = kLibrarySortScreens.contains(screen);
  final sorts = {...s.listSorts};
  if (library) {
    for (final other in kLibrarySortScreens) {
      if (other != screen) sorts.putIfAbsent(other.name, () => listSortOf(s, other).encode());
    }
  }
  sorts[screen.name] = spec.encode();
  // 1.9.2 does not know «numero di album»: it keeps the last criterion it does.
  final old = library && spec.key != SortKey.albumCount;
  return s.copyWith(
    listSorts: sorts,
    librarySort: old ? librarySortName(spec.key) : null,
    librarySortAscending: old ? spec.ascending : null,
  );
}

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

/// The usable entries of a received text; anything else is left out, never thrown.
Map<String, String> parseListSorts(Object? text) {
  if (text is! String || text.length > _maxWireLength) return const {};
  try {
    final json = jsonDecode(text);
    if (json is! Map) return const {};
    final raw = {for (final e in json.entries) if (e.value case final String v) '${e.key}': v};
    return {
      for (final screen in ListScreen.values)
        if (storedListSort(raw, screen) case final spec?) screen.name: spec.encode(),
    };
  } on FormatException {
    return const {};
  }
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

/// The received orders win screen by screen; the others stay.
AppSettings mergeListSorts(AppSettings s, String text) =>
    s.copyWith(listSorts: {...s.listSorts, ...parseListSorts(text)});

/// [sorts] without the three of the Library: they read the old pair again.
Map<String, String> withoutLibrarySorts(Map<String, String> sorts) => {
  for (final e in sorts.entries)
    if (!kLibrarySortScreens.any((s) => s.name == e.key)) e.key: e.value,
};
