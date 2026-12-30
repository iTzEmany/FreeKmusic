/// What a daylist slot reads in a song's genre (phase 273): the tags as before, and the computed genre and style.
library;

import '../../core/artist_key.dart' show matchKey;
import '../../core/genres/genre_table.dart';
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;

/// The names choices have been saved with since the first daylist: a genre keeps saving them (old saves match).
final _savedNames = {
  for (final n in const [
    'ambient', 'bossa nova', 'blues', 'cantautorato', 'classica', 'disco', 'elettronica', 'folk', 'funk', 'hip hop',
    'indie', 'jazz', 'lo-fi', 'metal', 'pop', 'punk', 'r&b', 'reggae', 'rock', 'soul',
  ])
    matchKey(n),
};

/// The names of a genre or style id. [saved]: the one a choice is saved with; [names]: what «preferiti» and
/// «evitati» compare. [renamed] is the user's own name.
typedef GenreNames = ({String saved, List<String> names});

GenreNames genreNames(String id, String? renamed) {
  final main = [for (final a in (kStyles[id] ?? kBigGenres[id] ?? styleName(id)).split('|')) matchKey(a)];
  final own = renamed == null ? null : matchKey(renamed);
  final known = [?own, ...main].where(_savedNames.contains).firstOrNull;
  return (saved: known ?? main.first, names: [main.first, ?known, ?own]);
}

/// The names «preferiti» and «evitati» compare for a song: its tags, and the computed genre and style.
List<String> tasteOf(List<String> tags, ShownGenre? pick) {
  if (pick == null) return tags;
  final style = pick.style == null ? null : genreNames(pick.style!, pick.styleName);
  final genre = genreNames(pick.genre, pick.genreName);
  return {...tags, ...?style?.names, ...genre.names}.where((g) => g.isNotEmpty).toList();
}
