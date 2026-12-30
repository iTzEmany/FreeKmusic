/// The number of suitable songs of a slot, as the editor shows it (R-412...R-414). Pure.
library;

import '../../core/artist_key.dart' show artistKey, matchKey;
import '../../core/daylist/daylist_filters.dart';
import '../../core/daylist/daylist_slots.dart';
import '../../core/tags/tag_reader.dart' show splitGenres;
import '../../data/db/app_database.dart' show Track;
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;
import 'daylist_builder.dart';
import 'daylist_taste.dart';

/// A light row: [key] is one song for the draw, [taste] what the genre rule reads, [tags] and [pick] what is shown.
typedef CountSong = ({int id, String key, List<String> taste, List<String> tags, ShownGenre? pick, SongSound sound});

/// [suitable] songs; [missing]: songs kept out only for data they lack, by filter; [without]: suitable songs with
/// that filter off; [included]: suitable songs with no value for it, in only because of «include». All counted once
/// per title and artist.
typedef DaylistCount = ({
  int suitable,
  Map<DaylistFilter, int> missing,
  Map<DaylistFilter, int> without,
  Map<DaylistFilter, int> included,
});

/// [songs]: the suitable ones, in the order given.
typedef DaylistCountResult = ({DaylistCount count, List<CountSong> songs});

const SongSound _unknown = (bpm: null, level: null, year: null, sung: null, langs: []);

List<CountSong> countSongs({
  required List<Track> tracks,
  required Map<int, List<String>> genresOf,
  required Map<int, ShownGenre> picks,
  required Map<int, SongSound> sounds,
}) => [
  for (final t in tracks)
    () {
      final all = genresOf[t.id];
      final tags = all != null && all.isNotEmpty ? all : splitGenres([t.genre]);
      final keys = all != null && all.isNotEmpty
          ? [for (final g in all) matchKey(g)]
          : DaylistBuilder.genresOf(t.genre);
      return (
        id: t.id,
        key: DaylistBuilder.songKey(t.title, artistKey(t.artist)),
        taste: tasteOf(keys, picks[t.id]),
        tags: tags,
        pick: picks[t.id],
        sound: sounds[t.id] ?? _unknown,
      );
    }(),
];

/// One pass. Each active filter is matched alone, so that a song says which filters stop it.
DaylistCountResult countSuitable(List<CountSong> songs, DaylistSlot slot) {
  final alone = [
    for (final f in slot.filters.active)
      (f, slot.filters.active.where((o) => o != f).fold(slot.filters, (a, o) => a.without(o))),
  ];
  // Matched with no «include», to tell the songs that are in only thanks to it.
  final strict = [
    for (final (f, only) in alone)
      if (slot.filters.includeUnknown.contains(f)) (f, only.copyWith(includeUnknown: const {})),
  ];
  final lacks = {for (final f in DaylistFilter.values) f: <String>{}};
  final has = {for (final f in DaylistFilter.values) f: <String>{}};
  final passes = daylistGenreRule(slot);
  final keys = <String>{};
  final suitable = <CountSong>[];
  final missing = {for (final f in DaylistFilter.values) f: <String>{}};
  final without = {for (final f in DaylistFilter.values) f: <String>{}};
  for (final s in songs) {
    // The genre rule of the draw.
    if (!passes(s.taste)) continue;
    var out = false;
    var stops = 0;
    DaylistFilter? stop;
    final lacking = <DaylistFilter>[];
    for (final (f, only) in alone) {
      final m = only.match(s.sound);
      if (!m.out && m.missing.isEmpty) continue;
      stops++;
      stop = f;
      if (m.out) out = true;
      if (m.missing.isNotEmpty) lacking.add(f);
    }
    if (stops == 0) {
      if (keys.add(s.key)) suitable.add(s);
      for (final (f, only) in strict) {
        (only.match(s.sound).missing.isEmpty ? has : lacks)[f]!.add(s.key);
      }
      continue;
    }
    if (stops == 1) without[stop]!.add(s.key);
    if (!out) {
      for (final f in lacking) {
        missing[f]!.add(s.key);
      }
    }
  }
  // A copy of a suitable song adds nothing: it is neither missing nor recovered.
  int extra(Set<String> of) => of.where((k) => !keys.contains(k)).length;
  return (
    count: (
      suitable: keys.length,
      missing: {for (final f in DaylistFilter.values) f: extra(missing[f]!)},
      without: {for (final f in DaylistFilter.values) f: keys.length + extra(without[f]!)},
      included: {for (final f in DaylistFilter.values) f: lacks[f]!.difference(has[f]!).length},
    ),
    songs: suitable,
  );
}

/// Decades of the library, ascending (1970 = 1970-1979).
List<int> countDecades(List<CountSong> songs) => {
  for (final s in songs)
    if (s.sound.year case final y? when y > 0) y ~/ 10 * 10,
}.toList()..sort();

/// Languages of the library, most frequent first (ties: by code).
List<String> countLangs(List<CountSong> songs) {
  final n = <String, int>{};
  for (final s in songs) {
    for (final l in s.sound.langs.toSet()) {
      n[l] = (n[l] ?? 0) + 1;
    }
  }
  return n.keys.toList()..sort((a, b) => n[a] != n[b] ? n[b]!.compareTo(n[a]!) : a.compareTo(b));
}
