import '../../../data/db/app_database.dart';
import '../../../data/repositories/artist_info_repository.dart';
import 'rule_ast.dart';

/// Country codes (upper case) a rule asks for with `nazionalita`.
Set<String> countriesOf(RuleExpr e) => switch (e) {
  RuleAnd(:final terms) => {for (final t in terms) ...countriesOf(t)},
  RuleOr(:final left, :final right) => {
    ...countriesOf(left),
    ...countriesOf(right),
  },
  RuleNot(:final inner) => countriesOf(inner),
  RuleContains(:final field, :final value) when field == RuleField.country => {
    value.toUpperCase(),
  },
  RuleIn(:final field, :final values) when field == RuleField.country => {
    for (final v in values) v.toUpperCase(),
  },
  _ => const {},
};

/// The distinct non-empty `tracks.artist` spellings, in query order.
Future<Set<String>> distinctArtists(AppDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT DISTINCT artist FROM tracks WHERE artist IS NOT NULL AND artist <> ''",
        readsFrom: {db.tracks},
      )
      .get();
  return {for (final r in rows) r.read<String>('artist')};
}

/// The `tracks.artist` spellings grouped by their main artist key
/// (`ArtistInfoRepository.keyOf`).
Map<String, List<String>> spellingsByKey(Iterable<String> artists) {
  final out = <String, List<String>>{};
  for (final a in artists) {
    (out[ArtistInfoRepository.keyOf(a)] ??= []).add(a);
  }
  return out;
}

/// The spellings of the artist with main key [key] in the library.
Future<List<String>> spellingsOf(AppDatabase db, String key) async =>
    spellingsByKey(await distinctArtists(db))[key] ?? const [];

/// For each country the rule mentions, the `tracks.artist` spellings whose main
/// artist (`ArtistInfoRepository.keyOf`) is stored in `artist_countries` with
/// that country. The key is a Dart normalisation SQL cannot reproduce, so it is
/// resolved here over the distinct artists of the library (not per track).
/// Pass the result to `toSql(countryArtists:)`.
Future<Map<String, List<String>>> countryArtistsOf(
  AppDatabase db,
  RuleExpr e, {
  Set<String>? artists, // already read by the caller (see distinctArtists)
}) async {
  final wanted = countriesOf(e);
  if (wanted.isEmpty) return const {};
  final byKey = <String, String>{};
  for (final r
      in await db
          .customSelect(
            'SELECT artist_key AS k, upper(country) AS c FROM artist_countries WHERE country IS NOT NULL',
          )
          .get()) {
    final c = r.read<String>('c');
    if (wanted.contains(c)) byKey[r.read<String>('k')] = c;
  }
  final out = {for (final c in wanted) c: <String>[]};
  if (byKey.isEmpty) return out;
  final spellings = spellingsByKey(artists ?? await distinctArtists(db));
  for (final e in byKey.entries) {
    out[e.value]!.addAll(spellings[e.key] ?? const []);
  }
  return out;
}

/// The fields a rule reads, to know which tables it depends on.
Set<RuleField> fieldsOf(RuleExpr e) => switch (e) {
  RuleAnd(:final terms) => {for (final t in terms) ...fieldsOf(t)},
  RuleOr(:final left, :final right) => {...fieldsOf(left), ...fieldsOf(right)},
  RuleNot(:final inner) => fieldsOf(inner),
  RuleContains(:final field) ||
  RuleIn(:final field) ||
  RuleNumber(:final field) => {field},
  _ => const {},
};

/// True when a rule reads `offline_files` (`solo-streaming`, `in-offline`).
bool usesOfflineFlag(RuleExpr e) => switch (e) {
  RuleAnd(:final terms) => terms.any(usesOfflineFlag),
  RuleOr(:final left, :final right) => usesOfflineFlag(left) || usesOfflineFlag(right),
  RuleNot(:final inner) => usesOfflineFlag(inner),
  RuleFlag(:final kind) => kind == RuleFlagKind.streamOnly || kind == RuleFlagKind.offline,
  _ => false,
};
