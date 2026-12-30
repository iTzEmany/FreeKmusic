/// Which own songs take the places of a daylist, and in what order the rows
/// come (R-420…R-422).
library;

import '../../core/artist_key.dart' show artistKey;
import '../../data/db/app_database.dart' show Track;
import '../shuffle_plus/suggestion_pool.dart'
    show SuggestionCandidate, suggestionArtistKey;
import 'daylist_builder.dart';
import 'daylist_store.dart';

/// Songs of one artist, unless the daylist cannot be filled otherwise.
const daylistPerArtist = 2;

/// The suggestions evenly among the own songs, then the same artist kept apart.
List<DaylistItem> daylistOrder(List<Track> own, List<SuggestionCandidate> sug) =>
    _apart(_spread(own, sug));

/// [want] of the candidates, in random order. The places go, in this order:
/// to songs not in the last daylists, the genres in equal parts; to the ones
/// of those daylists, longest out first; at most [daylistPerArtist] per artist
/// ([suggested] ones counted), more only when there is no other way.
List<Track> pickOwnSongs(
  DaylistPlan pl,
  int want,
  List<SuggestionCandidate> suggested,
) {
  final used = <int>{};
  final artists = <String, int>{};
  for (final c in suggested) {
    final a = suggestionArtistKey(c.result);
    artists[a] = (artists[a] ?? 0) + 1;
  }
  final artistOf = <int, String>{};
  bool take(Track t, int cap) {
    if (used.length >= want || used.contains(t.id)) return false;
    final a = artistOf[t.id] ??= _ownArtist(t);
    if ((artists[a] ?? 0) >= cap) return false;
    artists[a] = (artists[a] ?? 0) + 1;
    return used.add(t.id);
  }

  final queues = {for (final g in pl.groups) g: <Track>[]};
  // Fresh songs first, then the ones of the oldest daylist.
  final byAge = <int, List<Track>>{};
  for (final t in pl.candidates) {
    final age = pl.ageOf[t.id];
    byAge.putIfAbsent(age ?? DaylistStore.recentKept, () => []).add(t);
    if (age == null) {
      for (final g in pl.groupsOf[t.id]!) {
        queues[g]!.add(t);
      }
    }
  }
  final next = {for (final g in pl.groups) g: 0};
  final got = {for (final g in pl.groups) g: 0};
  final live = [...pl.groups];
  while (used.length < want && live.isNotEmpty) {
    var g = live.first;
    for (final other in live) {
      if (got[other]! < got[g]!) g = other;
    }
    var i = next[g]!;
    var found = false;
    while (!found && i < queues[g]!.length) {
      found = take(queues[g]![i++], daylistPerArtist);
    }
    next[g] = i;
    if (found) {
      got[g] = got[g]! + 1;
    } else {
      live.remove(g);
    }
  }

  final rest = [
    for (var age = DaylistStore.recentKept; age >= 0; age--) ...?byAge[age],
  ];
  for (final t in rest) {
    if (pl.ageOf.containsKey(t.id)) take(t, daylistPerArtist);
  }
  // One more per artist at a time, so that no artist takes the rest alone.
  for (var cap = daylistPerArtist + 1;
      used.length < want && used.length < rest.length;
      cap++) {
    for (final t in rest) {
      take(t, cap);
    }
  }
  return [
    for (final t in pl.candidates)
      if (used.contains(t.id)) t,
  ];
}

/// A song without an artist is nobody's: it counts alone.
String _ownArtist(Track t) {
  final a = artistKey(t.artist);
  return a.isEmpty ? '#${t.id}' : a;
}

/// [items] in the same order as far as the same artist never comes twice in
/// a row (whenever some order allows it).
List<DaylistItem> _apart(List<DaylistItem> items) {
  final left = [
    for (final i in items)
      (
        item: i,
        artist: i.track != null
            ? _ownArtist(i.track!)
            : suggestionArtistKey(i.suggestion!.result),
      ),
  ];
  final count = <String, int>{};
  for (final e in left) {
    count[e.artist] = (count[e.artist] ?? 0) + 1;
  }
  final out = <DaylistItem>[];
  String? last;
  while (left.isNotEmpty) {
    // An artist with more than half of what is left cannot wait.
    final must = count.entries
        .where((e) => e.value * 2 > left.length && e.key != last)
        .firstOrNull
        ?.key;
    var i = left.indexWhere(
      (e) => must != null ? e.artist == must : e.artist != last,
    );
    if (i < 0) i = 0;
    final e = left.removeAt(i);
    out.add(e.item);
    last = e.artist;
    count[e.artist] = count[e.artist]! - 1;
  }
  return out;
}

/// Suggestions evenly among the own songs.
List<DaylistItem> _spread(List<Track> own, List<SuggestionCandidate> sug) {
  final total = own.length + sug.length;
  final items = <DaylistItem>[];
  var o = 0, s = 0;
  for (var i = 0; i < total; i++) {
    final wantSug =
        s < sug.length &&
        (o >= own.length || (i + 1) * sug.length >= (s + 1) * total);
    items.add(
      wantSug ? DaylistItem.suggested(sug[s++]) : DaylistItem.own(own[o++]),
    );
  }
  return items;
}
