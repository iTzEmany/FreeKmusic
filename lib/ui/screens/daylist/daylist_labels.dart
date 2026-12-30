import '../../../core/artist_key.dart' show matchKey;
import '../../../core/daylist/daylist_filters.dart';
import '../../../core/genres/genre_table.dart';
import '../../../data/db/app_database.dart' show GenreRule;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/genre_names.dart';
import '../../../services/daylist/daylist_genres.dart' show kGenreKey;
import '../../../services/daylist/daylist_taste.dart' show genreNames;

/// Name of the slot at [i] (0 early morning ... 7 late night).
String daylistSlotName(AppLocalizations l, int i) => switch (i) {
  0 => l.daylistSlot0,
  1 => l.daylistSlot1,
  2 => l.daylistSlot2,
  3 => l.daylistSlot3,
  4 => l.daylistSlot4,
  5 => l.daylistSlot5,
  6 => l.daylistSlot6,
  _ => l.daylistSlot7,
};

/// «HH:00».
String daylistHour(int h) => '${(h % 24).toString().padLeft(2, '0')}:00';

/// The slot name and up to 3 genres, joined by commas (D-440).
String daylistName(
  AppLocalizations l,
  int slotIndex,
  List<String> genres, [
  Map<String, GenreRule> rules = const {},
]) => [
  daylistSlotName(l, slotIndex),
  ...{for (final g in genres.take(3)) daylistGenreLabel(l, g, rules)},
].join(', ');

/// A genre of a daylist: a computed one reads as in Libreria › Generi, a tag as spelled.
String daylistGenreLabel(AppLocalizations l, String g, [Map<String, GenreRule> rules = const {}]) {
  if (!g.startsWith(kGenreKey)) return genreDisplay(g);
  final id = g.substring(kGenreKey.length);
  return genreLabelOf(l, id, rules[id]?.name);
}

/// A saved «preferito» or «evitato»: the genre's or style's name when it stands for one, else as written.
String daylistChoiceLabel(AppLocalizations l, String saved, Map<String, GenreRule> rules) {
  final key = matchKey(saved);
  final id = [...kBigGenres.keys, ...kStyles.keys]
      .where((id) => id != kOtherGenre && genreNames(id, rules[id]?.name).names.contains(key))
      .firstOrNull;
  return id == null ? genreDisplay(saved) : genreLabelOf(l, id, rules[id]?.name);
}

const _genreNames = {
  'bossa nova': 'Bossa nova',
  'hip hop': 'Hip hop',
  'lo fi': 'Lo-Fi',
  'r and b': 'R&B',
};

/// [_genreNames] words that may be part of a longer key («r and b soul»).
const _genreParts = {'r and b': 'R&B', 'lo fi': 'Lo-Fi'};

/// Readable genre name for a [matchKey] key or a user spelling.
String genreDisplay(String g) {
  final k = matchKey(g);
  final named = _genreNames[k];
  if (named != null) return named;
  if (g != k || g.isEmpty) return g;
  var out = k;
  for (final e in _genreParts.entries) {
    out = out.replaceAllMapped(
      RegExp('(^| )${e.key}(?= |\$)'),
      (m) => '${m[1]}${e.value}',
    );
  }
  return out[0].toUpperCase() + out.substring(1);
}

/// The house dot between the parts of a filter line (the mockup's).
String daylistDotted(Iterable<String> parts) => parts.join(' \u00B7 ');

/// «a, b e c».
String daylistListed(AppLocalizations l, List<String> parts) => parts.length < 2
    ? parts.join()
    : l.daylistAnd(parts.sublist(0, parts.length - 1).join(', '), parts.last);

/// «'70», «2000».
String daylistDecade(int decade) => decade >= 1900 && decade < 2000 ? "'${decade % 100 ~/ 10}0" : '$decade';

/// «60–90 BPM», «fino a 120 BPM», «da 120 BPM»; null = the whole slider.
String? daylistBpmText(AppLocalizations l, int? min, int? max) => switch ((min, max)) {
  (null, null) => null,
  (null, final max?) => l.daylistBpmUpTo(max),
  (final min?, null) => l.daylistBpmFrom(min),
  (final min?, final max?) => '$min–$max BPM',
};

/// Level 0-2 by name.
String daylistLevelName(AppLocalizations l, int level) => l.traitLevel(const ['low', 'medium', 'high'][level]);

/// Inside a sentence: only the Romance languages of the app write these in lower case.
String _inline(AppLocalizations l, String s) =>
    const {'it', 'es', 'fr', 'pt'}.contains(l.localeName.split('_').first) ? s.toLowerCase() : s;

/// «71 BPM · bassa · 1977 · cantato · italiano»: what is known of a song, the rest is left out.
String daylistSongData(AppLocalizations l, SongSound s) => daylistDotted([
  if (s.bpm case final bpm?) l.traitBpm(bpm.round()),
  if (s.level case final level?) _inline(l, daylistLevelName(l, level)),
  if (s.year case final year? when year > 0) '$year',
  if (s.sung case final sung?) _inline(l, sung ? l.traitSung : l.traitInstrumental),
  for (final c in s.langs) _inline(l, l.traitLanguageName(c)),
]);

/// The filters of a slot in one line («fino a 120 BPM», the decades, the language); null without filters.
String? daylistFiltersText(AppLocalizations l, DaylistFilters f) {
  String inline(String s) => _inline(l, s);
  final parts = [
    ?daylistBpmText(l, f.bpmMin, f.bpmMax),
    if (f.levels.isNotEmpty)
      l.daylistFilterIntensity(
        daylistListed(l, [for (final i in f.levels.toList()..sort()) inline(daylistLevelName(l, i))]),
      ),
    if (f.decades.isNotEmpty)
      l.daylistFilterEra(daylistListed(l, [for (final d in f.decades.toList()..sort()) daylistDecade(d)])),
    if (f.sung case final sung?) inline(sung ? l.traitSung : l.traitInstrumental),
    if (f.langs.isNotEmpty) daylistListed(l, [for (final c in f.langs.toList()..sort()) inline(l.traitLanguageName(c))]),
  ];
  return parts.isEmpty ? null : daylistDotted(parts);
}
