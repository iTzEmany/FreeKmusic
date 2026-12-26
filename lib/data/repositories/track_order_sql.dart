import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sort_spec.dart';
import 'track_trim.dart';

/// The `ORDER BY` terms of [s] on `tracks`: (expression, descending).
List<(String, bool)> _terms(SortSpec s) {
  const title = ('title COLLATE NOCASE', false);
  // A track without the value comes last in both directions.
  final column = switch (s.key) {
    SortKey.recent => 'last_played_at',
    SortKey.plays => 'play_count',
    SortKey.favorited => 'favorited_at',
    _ => null,
  };
  if (column != null) {
    return [('$column IS NULL', false), (column, !s.ascending), title, ('id', false)];
  }
  const disc = ('disc_number', false), number = ('track_number', false);
  final natural = switch (s.key) {
    SortKey.title => [title],
    SortKey.artist => [('artist COLLATE NOCASE', false), title],
    SortKey.album => [('album COLLATE NOCASE', false), disc, number],
    SortKey.year => [('year', true), title],
    SortKey.added => [('added_at', true)],
    SortKey.duration => [(playedDurationSql(), true)],
    _ => [('album_key', false), disc, number, title],
  };
  if (s.ascending == s.key.ascendingForTracks) return natural;
  // The other direction is the same list from the last row up (ties included),
  // except that rows without year, date or duration stay last.
  final missing = switch (s.key) {
    SortKey.year => 'COALESCE(year, 0) = 0',
    SortKey.added => 'added_at = 0',
    SortKey.duration => 'COALESCE(${playedDurationSql()}, 0) = 0',
    _ => null,
  };
  return [
    if (missing != null) (missing, false),
    for (final (e, desc) in natural) (e, !desc),
    ('id', true),
  ];
}

/// [_terms] for a drift `select(tracks)`.
List<OrderingTerm Function($TracksTable)> trackOrderingTerms(SortSpec sort) => [
  for (final (e, desc) in _terms(sort))
    (_) => OrderingTerm(expression: CustomExpression<String>(e), mode: desc ? OrderingMode.desc : OrderingMode.asc),
];

/// The `ORDER BY` of [sort] in SQL, or a shuffle that stays the same for a
/// given [randomSeed].
String trackOrderSql(SortSpec sort, int? randomSeed, {bool mostPlayed = false}) {
  if (mostPlayed) {
    return 'play_count DESC, COALESCE(last_played_at, 0) DESC, title COLLATE NOCASE';
  }
  if (randomSeed != null) {
    // Not linear in the id (a seed would only rotate the order).
    final s = randomSeed.abs() % 1000003;
    return '(((((id + $s) * (id + $s)) % 1000003) * 104729) + id * 7919) % 1000003, id';
  }
  return [for (final (e, desc) in _terms(sort)) desc ? '$e DESC' : e].join(', ');
}
