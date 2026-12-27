import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart' show GenreRule;
import '../data/repositories/genre_pick_repository.dart';
import '../data/repositories/library_queries.dart' show GenreSummary;
import '../l10n/genre_names.dart';
import '../l10n/l10n_for.dart';
import 'cache_for.dart';
import 'database_providers.dart';
import 'settings_providers.dart';

/// What a genre page lists: a big genre (null: without genre), all of it, one style, or [kRestStyle].
typedef GenreFilter = ({String? genre, String? style});

/// «Altro»: the songs of none of the styles that have a row of their own.
const kRestStyle = '+rest';

/// A style with fewer songs than this has no row: it is in «Altro».
const kMinStyleSongs = 3;

/// What the UI may write and read of a song's genre and of the user's renames and merges.
class GenreOps {
  GenreOps(this._picks);

  final GenrePickRepository _picks;

  Future<TrackGenrePick?> pickOf(int trackId) => _picks.pickOf(trackId);
  Future<void> setManual(List<int> trackIds, String genre, [String? style]) => _picks.setManual(trackIds, genre, style);
  Future<void> clearManual(List<int> trackIds) => _picks.clearManual(trackIds);
  Future<void> rename(String id, String? name) => _picks.rename(id, name);
  Future<bool> merge(String from, String to) => _picks.merge(from, to);
  Future<void> unmerge(String from) => _picks.unmerge(from);
}

final genreOpsProvider = Provider<GenreOps>((ref) => GenreOps(ref.watch(genrePickRepositoryProvider)));

/// The computed genres of the library with their styles (one query), biggest first.
final genreListProvider = StreamProvider<List<GenreCount>>(
  (ref) => ref.watch(genrePickRepositoryProvider).watchGenres(),
  retry: shortRetry,
);

/// The user's renames and merges, by genre or style id.
final genreRulesProvider = StreamProvider<Map<String, GenreRule>>(
  (ref) => ref.watch(genrePickRepositoryProvider).watchRules(),
  retry: shortRetry,
);

List<({String id, int count})> _bigStyles(GenreCount g) =>
    [for (final s in g.styles) if (s.count >= kMinStyleSongs) s]..sort((a, b) => b.count.compareTo(a.count));

/// The style rows of a genre page: the big ones, the [chosen] one even if small, then «Altro» with the rest.
/// Empty when there is nothing to choose between.
List<({String id, int count})> genreStyleRows(GenreCount g, {String? chosen}) {
  final big = _bigStyles(g);
  final small = [for (final s in g.styles) if (s.id == chosen && s.count < kMinStyleSongs) s];
  final rest = g.count - big.fold<int>(0, (sum, s) => sum + s.count);
  if (big.isEmpty && small.isEmpty) return const [];
  return [...big, ...small, if (rest > 0 && big.isNotEmpty) (id: kRestStyle, count: rest)];
}

/// The styles «Altro» leaves out, as one stable string for `select`.
String bigStyleIds(List<GenreCount>? list, String? genre) =>
    [for (final g in list ?? const <GenreCount>[]) if (g.id == genre) ..._bigStyles(g).map((s) => s.id)].join('\n');

/// The genres and styles as the Library lens searches them: shown names, with the id that opens their page.
final genreSummariesProvider = Provider<List<GenreSummary>>((ref) {
  final l = l10nFor(ref.watch(settingsProvider.select((s) => s.language)));
  final rules = ref.watch(genreRulesProvider).value ?? const <String, GenreRule>{};
  return [
    for (final g in ref.watch(genreListProvider).value ?? const <GenreCount>[])
      if (g.id case final id?) ...[
        GenreSummary(genreLabelOf(l, id, rules[id]?.name), g.count, g.coverKey, id),
        for (final s in g.styles) GenreSummary(genreLabelOf(l, s.id, rules[s.id]?.name), s.count, g.coverKey, s.id),
      ],
  ];
});

/// Whether the styles block of the genre pages is open: remembered.
final genreStylesOpenProvider = NotifierProvider<GenreStylesOpen, bool>(GenreStylesOpen.new);

class GenreStylesOpen extends Notifier<bool> {
  @override
  bool build() => ref.watch(settingsStoreProvider).genreStylesOpen;

  Future<void> set(bool open) async {
    state = open;
    await ref.read(settingsStoreProvider).writeGenreStylesOpen(open);
  }
}
