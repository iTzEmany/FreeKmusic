/// What a daylist slot reads in a song's genre (phase 273): the tags as before, and the computed genre and style.
library;

import '../../core/artist_key.dart' show matchKey;
import '../../core/daylist/mood_table.dart';
import '../../core/genres/genre_table.dart';
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;

/// [genres]: what «preferiti» and «evitati» compare. [moods]: the user's own entries for any of those names, else
/// the tags' moods plus those of the computed style (or genre); null when [genres] alone say the same.
typedef SongTaste = ({List<String> genres, Set<Mood>? moods});

/// The names of a genre or style id. [all]: every name the table has for it; [known]: the one the mood table
/// has an entry for; [names]: what «preferiti» and «evitati» compare. [renamed] is the user's own name.
typedef GenreNames = ({List<String> all, String? known, List<String> names});

GenreNames genreNames(String id, String? renamed, MoodTable table) {
  final main = [for (final a in (kStyles[id] ?? kBigGenres[id] ?? styleName(id)).split('|')) matchKey(a)];
  final own = renamed == null ? null : matchKey(renamed);
  final known = [?own, ...main].where(table.knows).firstOrNull;
  return (all: [...main, ?own], known: known, names: [main.first, ?known, ?own]);
}

/// The moods a genre, or a style inside it, has in the settings. [inherited]: a style taking its genre's.
({Set<Mood> moods, bool inherited}) moodsShown(MoodTable table, GenreNames genre, [GenreNames? style]) {
  final ofStyle = style?.all.where(table.isOwn) ?? const <String>[];
  if (ofStyle.isNotEmpty) return (moods: table.moodsOfAll(ofStyle), inherited: false);
  final ofGenre = genre.all.where(table.isOwn);
  if (ofGenre.isNotEmpty) return (moods: table.moodsOfAll(ofGenre), inherited: style != null);
  if (style?.known case final k?) return (moods: table.moodsOf(k), inherited: false);
  return (moods: table.moodsOf(genre.known ?? ''), inherited: style != null);
}

SongTaste tasteOf(List<String> tags, ShownGenre? pick, MoodTable table) {
  if (pick == null) return (genres: tags, moods: null);
  final style = pick.style == null ? null : genreNames(pick.style!, pick.styleName, table);
  final genre = genreNames(pick.genre, pick.genreName, table);
  final moodKey = style?.known ?? genre.known;
  // By hand: the style's own entries, else the genre's (D-1440); a tag's other names count too.
  final ofStyle = style?.all.where(table.isOwn) ?? const <String>[];
  final mine = {
    ...tags.where((t) => table.isOwn(t) && !genre.all.contains(t)),
    ...ofStyle.isNotEmpty ? ofStyle : genre.all.where(table.isOwn),
  };
  return (
    genres: {...tags, ...?style?.names, ...genre.names}.where((g) => g.isNotEmpty).toList(),
    moods: mine.isNotEmpty
        ? table.moodsOfAll(mine)
        : moodKey == null
        ? null
        : {...table.moodsOfAll(tags), ...table.moodsOf(moodKey)},
  );
}
