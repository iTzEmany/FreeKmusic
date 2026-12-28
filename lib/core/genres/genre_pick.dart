/// The one rule that gives a song its big genre and style (phase 273). Pure.
library;

import 'genre_table.dart';

/// Stored by index in `genre_labels.source`: append only.
enum GenreSource { file, itunes, deezer, musicbrainz, discogs }

/// What a label describes.
enum GenreLevel { song, album, file, artist }

class GenreLabel {
  const GenreLabel(this.name, this.source, this.level, [this.weight = 1]);

  final String name;
  final GenreSource source;
  final GenreLevel level;

  /// Votes (MusicBrainz); 0 or less is ignored. Compared only within the same source and level.
  final int weight;
}

class GenrePick {
  const GenrePick(this.genre, [this.style, this.label]);

  /// Null = no genre at all.
  final String? genre;
  final String? style;

  /// The label that decided.
  final GenreLabel? label;
}

typedef _Item = ({GenreRef ref, double score, GenreLabel label});

const _levelFactor = {GenreLevel.song: 4, GenreLevel.file: 3, GenreLevel.album: 1, GenreLevel.artist: 1};
const _trust = {
  GenreSource.discogs: 3,
  GenreSource.musicbrainz: 2,
  GenreSource.itunes: 2,
  GenreSource.file: 2,
  GenreSource.deezer: 1,
};

/// «Pop» (or «Musica italiana») alone is what shops write on everything: anything more precise beats it.
bool _vague(_Item i) => (i.ref.genre == 'pop' || i.ref.genre == 'italian') && i.ref.style == null;

bool _known(_Item i) => i.ref.genre != kOtherGenre;

/// Picks from [labels]. The song, album and file labels are the song's own information; the artist ones only
/// fill what that leaves open. [handEdited] (the song was edited by hand): the file's genre stays.
GenrePick pickGenre(Iterable<GenreLabel> labels, {bool handEdited = false}) {
  final list = [for (final l in labels) if (l.weight > 0) l];
  final top = <(GenreSource, GenreLevel), int>{};
  for (final l in list) {
    final k = (l.source, l.level);
    if (l.weight > (top[k] ?? 0)) top[k] = l.weight;
  }
  final items = <_Item>[
    for (final l in list)
      for (final ref in lookupGenre(l.name))
        (
          ref: ref,
          score: _levelFactor[l.level]! * _trust[l.source]! * l.weight / top[(l.source, l.level)]! *
              (ref.style == null ? 1 : 1.5),
          label: l,
        ),
  ];
  GenrePick refine(GenrePick p) {
    if (p.style != null) return p;
    final s = _best(items.where((i) => i.ref.genre == p.genre && i.ref.style != null));
    return s == null ? p : GenrePick(p.genre, s.style, s.label);
  }

  if (handEdited) {
    // A bare «Pop» does not count: any edit (a title too) marks the song, and «Genere» has its own choice.
    final hand = _best(items.where((i) => i.label.source == GenreSource.file && _known(i) && !_vague(i)));
    if (hand != null) return refine(hand);
  }
  final own = items.where((i) => i.label.level != GenreLevel.artist).toList();
  final precise = _best(own.where((i) => _known(i) && !_vague(i)));
  if (precise != null) return refine(precise);
  final artist = _best(items.where((i) => i.label.level == GenreLevel.artist));
  if (artist != null && artist.genre != kOtherGenre) return artist;
  return _best(own.where(_vague)) ?? _best(items) ?? const GenrePick(null);
}

/// The genre with the highest total (a style wins an equal total, then the written order), its best style.
GenrePick? _best(Iterable<_Item> items) {
  var list = items.toList();
  if (list.any(_known)) list = list.where(_known).toList();
  if (list.isEmpty) return null;
  final genres = <String, double>{};
  final styles = <String, double>{};
  for (final i in list) {
    genres.update(i.ref.genre, (v) => v + i.score, ifAbsent: () => i.score);
    final s = i.ref.style;
    if (s != null) styles.update(s, (v) => v + i.score, ifAbsent: () => i.score);
  }
  int styled(String g) => styles.keys.any((s) => genreOfStyle(s) == g) ? 0 : 1;
  final genre = (genres.keys.toList()
        ..sort((a, b) {
          var c = genres[b]!.compareTo(genres[a]!);
          if (c == 0) c = styled(a) - styled(b);
          return c != 0 ? c : genreOrder[a]!.compareTo(genreOrder[b]!);
        }))
      .first;
  final inside = styles.keys.where((s) => genreOfStyle(s) == genre).toList()
    ..sort((a, b) {
      final c = styles[b]!.compareTo(styles[a]!);
      return c != 0 ? c : styleOrder[a]!.compareTo(styleOrder[b]!);
    });
  final style = inside.firstOrNull;
  final deciding = list.where((i) => i.ref.genre == genre && (style == null || i.ref.style == style)).toList()
    ..sort((a, b) {
      var c = b.score.compareTo(a.score);
      if (c == 0) c = a.label.source.index - b.label.source.index;
      return c != 0 ? c : a.label.name.compareTo(b.label.name);
    });
  return GenrePick(genre, style, deciding.first.label);
}

/// Applies the user's merges ([into]: id → id). A style goes to a style or a genre, a genre only to a genre.
GenreRef? mergedGenre(String? genre, String? style, Map<String, String> into) {
  var g = genre, s = style;
  final seen = <String>{};
  while (s != null && into[s] != null && seen.add(s)) {
    final to = into[s]!;
    final isStyle = to.contains('.');
    g = isStyle ? genreOfStyle(to) : to;
    s = isStyle ? to : null;
  }
  while (g != null && into[g] != null && seen.add(g)) {
    g = into[g];
  }
  return g == null ? null : (genre: g, style: s);
}

/// Whether «[from] into [to]» is allowed: same or higher kind, no loop.
bool canMergeGenre(String from, String to, Map<String, String> into) {
  if (!from.contains('.') && to.contains('.')) return false;
  final seen = <String>{};
  for (String? t = to; t != null && seen.add(t); t = into[t]) {
    if (t == from) return false;
  }
  return true;
}
