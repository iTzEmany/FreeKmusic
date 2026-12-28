/// What a daylist slot reads in a song's genre (phase 273): the tags as before, and the computed genre and style.
library;

import '../../core/artist_key.dart' show matchKey;
import '../../core/daylist/mood_table.dart';
import '../../core/genres/genre_table.dart';
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;

/// [genres]: what «preferiti» and «evitati» compare. [moods]: the user's own entries for any of those names, else
/// the tags' moods plus those of the computed style (or genre); null when [genres] alone say the same.
typedef SongTaste = ({List<String> genres, Set<Mood>? moods});

SongTaste tasteOf(List<String> tags, ShownGenre? pick, MoodTable table) {
  if (pick == null) return (genres: tags, moods: null);
  // A genre's names in the computed table: its main one, the one the mood table knows, the user's own.
  (String?, List<String>, List<String>) names(String id, String? renamed) {
    final all = [for (final a in (kStyles[id] ?? kBigGenres[id] ?? styleName(id)).split('|')) matchKey(a)];
    final own = renamed == null ? null : matchKey(renamed);
    final known = [?own, ...all].where(table.knows).firstOrNull;
    return (known, [all.first, ?known, ?own], [...all, ?own]);
  }

  final style = pick.style == null ? null : names(pick.style!, pick.styleName);
  final genre = names(pick.genre, pick.genreName);
  final moodKey = style?.$1 ?? genre.$1;
  final mine = {...tags, ...?style?.$3, ...genre.$3}.where(table.isOwn);
  return (
    genres: {...tags, ...?style?.$2, ...genre.$2}.where((g) => g.isNotEmpty).toList(),
    moods: mine.isNotEmpty
        ? table.moodsOfAll(mine)
        : moodKey == null
        ? null
        : {...table.moodsOfAll(tags), ...table.moodsOf(moodKey)},
  );
}
