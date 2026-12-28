import '../../../core/artist_key.dart' show matchKey;
import '../../../core/genres/genre_table.dart';
import '../../../data/db/app_database.dart' show GenreRule;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/genre_names.dart';
import '../../../core/daylist/mood_table.dart';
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

String daylistMoodName(AppLocalizations l, Mood m) => switch (m) {
  Mood.energetic => l.daylistMoodEnergetic,
  Mood.cheerful => l.daylistMoodCheerful,
  Mood.calm => l.daylistMoodCalm,
  Mood.relaxing => l.daylistMoodRelaxing,
  Mood.melancholic => l.daylistMoodMelancholic,
  Mood.focus => l.daylistMoodFocus,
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
String daylistChoiceLabel(AppLocalizations l, String saved, MoodTable table, Map<String, GenreRule> rules) {
  final key = matchKey(saved);
  final id = [...kBigGenres.keys, ...kStyles.keys]
      .where((id) => id != kOtherGenre && genreNames(id, rules[id]?.name, table).names.contains(key))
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
