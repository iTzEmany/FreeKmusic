/// The shown genre of a song and the genres in a daylist's name (phase 274).
library;

import '../../core/artist_key.dart' show matchKey;
import '../../core/genres/genre_table.dart';
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;

/// Marks a computed genre or style id apart from a tag's text.
const kGenreKey = 'g:';

/// A big genre and style as keys (`g:rock`, `g:rock.punk`), or a tag as [matchKey] with no style.
typedef GenreShown = ({String genre, String? style});

/// The keys a tag may stand for, among the genres in [picks]: a tag «Rock» and a computed rock are one genre.
Map<String, String> canonicalGenreKeys(Iterable<ShownGenre> picks) => {
  for (final p in picks)
    for (final (id, renamed) in [(p.genre, p.genreName), if (p.style case final s?) (s, p.styleName)])
      for (final name in [(kBigGenres[id] ?? styleName(id)).split('|').first, ?renamed])
        if (name.isNotEmpty) matchKey(name): '$kGenreKey$id',
};

/// The computed genre of a song, else its [tags].
List<GenreShown> shownGenresOf(ShownGenre? pick, List<String> tags, Map<String, String> canonical) {
  if (pick != null) {
    final style = pick.style;
    return [(genre: '$kGenreKey${pick.genre}', style: style == null ? null : '$kGenreKey$style')];
  }
  return [
    for (final t in tags)
      // A tag that names a style stands for the style inside its genre.
      switch (canonical[t]) {
        null => (genre: t, style: null),
        final k when k.contains('.') => (genre: '$kGenreKey${genreOfStyle(k.substring(kGenreKey.length))}', style: k),
        final k => (genre: k, style: null),
      },
  ];
}

/// Up to [max] labels, one per genre, most present first (ties: first seen). A genre is named by its most
/// present style when that style holds at least two thirds of the genre's songs, else by itself.
List<String> daylistNameGenres(Iterable<Iterable<GenreShown>> songs, {int max = 3}) {
  final genres = <String, int>{};
  final styles = <String, Map<String, int>>{};
  for (final song in songs) {
    for (final g in {for (final e in song) e.genre}) {
      genres[g] = (genres[g] ?? 0) + 1;
    }
    for (final e in {...song}) {
      if (e.style case final s?) {
        final of = styles.putIfAbsent(e.genre, () => {});
        of[s] = (of[s] ?? 0) + 1;
      }
    }
  }
  final order = genres.keys.toList();
  final top = [...order]..sort((a, b) {
    final c = genres[b]!.compareTo(genres[a]!);
    return c != 0 ? c : order.indexOf(a).compareTo(order.indexOf(b));
  });
  return [
    for (final g in top.take(max))
      styles[g]?.entries.where((s) => s.value * 3 >= genres[g]! * 2).firstOrNull?.key ?? g,
  ];
}
