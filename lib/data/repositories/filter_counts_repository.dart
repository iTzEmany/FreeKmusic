import 'package:drift/drift.dart';

import 'track_kinds.dart';
import '../../core/artist_credits.dart';
import '../../core/text_utils.dart';
import '../../l10n/genre_names.dart' show genreIdsNamed;
import '../../core/genres/genre_table.dart';
import '../db/app_database.dart';
import 'artist_info_repository.dart';
import 'enrich_filter_queries.dart';

/// The lists of values the filter editor offers (F-91, D-393).
enum FilterList { artists, albumArtists, genres, countries, labels }

/// One value of a list and how many visible tracks carry it. [value] is what
/// goes into the rule (artist name, genre, ISO country code, label).
class ValueCount {
  const ValueCount(this.value, this.count);
  final String value;
  final int count;

  @override
  bool operator ==(Object other) => other is ValueCount && other.value == value && other.count == count;
  @override
  int get hashCode => Object.hash(value, count);
  @override
  String toString() => '$value:$count';
}

// Visible music tracks, as in the rest of the library.
final _visible = "t.missing = 0 AND t.ignored = 0 AND ${libraryRowSql('t')}";

/// A value of a list with the key its search and sort use, computed once.
typedef KeyedCount = ({ValueCount value, String key});

/// Aggregate counts for the editor's lists (D-394). Everything is SQL over the
/// database executor (off the UI thread). Each value is grouped the way the rule
/// `campo:"V"` compares it (`TRIM` + `NOCASE` in SQL), so a count is exactly the
/// number of tracks the rule selects; only the countries go through Dart, because
/// their key is the main artist's `matchKey`.
class FilterCountsRepository {
  FilterCountsRepository(this._db);

  final AppDatabase _db;

  /// Values of [list] with their track counts, most tracks first then by name;
  /// [query] keeps those whose name contains it (case, accents, spaces ignored).
  Future<List<ValueCount>> counts(FilterList list, {String query = ''}) async =>
      [for (final k in filterKeyed(await load(list), query)) k.value];

  /// [all] narrowed to the names containing [query]; in memory, no query.
  static List<KeyedCount> filterKeyed(List<KeyedCount> all, String query) {
    final q = normalize(query);
    return q.isEmpty ? all : [for (final k in all) if (k.key.contains(q)) k];
  }

  /// The whole list, sorted, with the normalised name of each value.
  Future<List<KeyedCount>> load(FilterList list, {String Function(String id, String? renamed)? genreName}) async {
    final all = switch (list) {
      FilterList.artists => await _artists(),
      FilterList.albumArtists => await _albumArtists(),
      FilterList.genres => await _genres(genreName),
      FilterList.countries => await _countries(),
      FilterList.labels => await _labels(),
    };
    final keyed = [for (final v in all) (value: v, key: normalize(v.value))];
    keyed.sort((a, b) {
      final c = b.value.count.compareTo(a.value.count);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
    return keyed;
  }

  Future<List<ValueCount>> _grouped(String sql, Set<TableInfo> from) async {
    final rows = await _db.customSelect(sql, readsFrom: from).get();
    return [for (final r in rows) ValueCount(r.read<String>('v'), r.read<int>('n'))];
  }

  // `artista:"X"` takes the tracks crediting X, alone or with others.
  Future<List<ValueCount>> _artists() async {
    final rows = await _grouped(
      "SELECT t.artist AS v, COUNT(*) AS n FROM tracks t WHERE $_visible "
      "AND trim(COALESCE(t.artist, '')) <> '' GROUP BY t.artist",
      {_db.tracks},
    );
    final credits = LibraryCredits([for (final r in rows) r.value]);
    final byKey = <String, ValueCount>{};
    for (final r in rows) {
      for (final name in credits.namesOf(r.value)) {
        final cur = byKey[creditKey(name)];
        byKey[creditKey(name)] = ValueCount(
          cur != null && cur.value.compareTo(name) < 0 ? cur.value : name,
          (cur?.count ?? 0) + r.count,
        );
      }
    }
    return byKey.values.toList();
  }

  // `artistaalbum:"X"` is TRIM(album_artist) COLLATE NOCASE = X.
  Future<List<ValueCount>> _albumArtists() => _grouped(
        "SELECT MIN(trim(t.album_artist)) AS v, COUNT(*) AS n FROM tracks t WHERE $_visible "
        "AND trim(COALESCE(t.album_artist, '')) <> '' GROUP BY trim(t.album_artist) COLLATE NOCASE",
        {_db.tracks},
      );

  // `genere:"X"`: any genre of track_genres or the old tracks.genre column, and with [genreName] the computed
  // genre and style (phase 273). Every value counts both sides, as the rule does: the computed genres called so
  // in any language, renamed so or of a user's own style of that name.
  Future<List<ValueCount>> _genres(String Function(String id, String? renamed)? genreName) async {
    // ASCII case only, as the rule's NOCASE.
    String fold(String s) => s.replaceAllMapped(RegExp('[A-Z]'), (m) => m[0]!.toLowerCase());
    final byName = <String, ({String name, Set<int> ids})>{};
    Set<int> value(String name) {
      final key = fold(name);
      final entry = byName.putIfAbsent(key, () => (name: name, ids: <int>{}));
      // The smallest spelling, as MIN() did.
      if (name.compareTo(entry.name) < 0) byName[key] = (name: name, ids: entry.ids);
      return entry.ids;
    }

    final raw = await _db.customSelect(
      "SELECT x.id AS id, trim(g) AS v FROM ("
      "SELECT g.track_id AS id, g.genre AS g FROM track_genres g "
      "UNION SELECT t.id, t.genre FROM tracks t WHERE t.genre IS NOT NULL) x "
      "JOIN tracks t ON t.id = x.id WHERE $_visible AND trim(g) <> ''",
    ).get();
    for (final r in raw) {
      value(r.read<String>('v')).add(r.read<int>('id'));
    }
    final listed = <String>{}, listedIds = <String>{}; // the computed values, by name and id
    if (genreName != null) {
      final byId = <String, Set<int>>{}, byOwnName = <String, Set<int>>{};
      final computed = await _db.customSelect(
        'SELECT t.id AS id, j.key AS k, j.value AS g, r.name AS n FROM genre_picks p JOIN tracks t ON t.id = p.track_id '
        'JOIN json_each(json_array(p.genre, p.style, p.shown_genre, p.shown_style)) j '
        'LEFT JOIN genre_rules r ON r.id = j.value WHERE $_visible AND j.value IS NOT NULL',
      ).get();
      for (final r in computed) {
        final id = r.read<int>('id'), genre = r.read<String>('g'), renamed = r.readNullable<String>('n');
        (byId[genre] ??= {}).add(id);
        final own = genre.indexOf('.u:');
        for (final name in [?renamed, if (own >= 0) genre.substring(own + 3)]) {
          (byOwnName[fold(name.trim())] ??= {}).add(id);
        }
        if (r.read<int>('k') >= 2) {
          // The shown ones are values.
          value(genreName(genre, renamed)).add(id);
          listed.add(fold(genreName(genre, renamed)));
          listedIds.add(genre);
        }
      }
      for (final MapEntry(:key, value: e) in byName.entries) {
        e.ids.addAll([for (final id in genreIdsNamed(e.name)) ...?byId[id], ...?byOwnName[key]]);
      }
      // Another spelling of a genre or style already listed is not offered; a saved rule with it works as before.
      byName.removeWhere((key, e) {
        if (listed.contains(key)) return false;
        final refs = lookupGenre(e.name);
        return refs.isNotEmpty && refs.every((r) => listedIds.contains(r.style ?? r.genre));
      });
    }
    return [for (final e in byName.values) ValueCount(e.name, e.ids.length)];
  }

  Future<List<ValueCount>> _labels() => _grouped(
        "SELECT MIN(trim(l)) AS v, COUNT(*) AS n FROM (SELECT ${labelSql()} AS l FROM track_enrich e "
        "JOIN tracks t ON t.id = e.track_id WHERE $_visible) "
        "WHERE typeof(l) = 'text' AND trim(l) <> '' GROUP BY trim(l) COLLATE NOCASE",
        {_db.trackEnrich, _db.tracks},
      );

  // Only countries that were found; `nazionalita` matches tracks by their exact
  // artist spelling, whose main artist has the country.
  Future<List<ValueCount>> _countries() async {
    final byKey = {
      for (final c in await _db.select(_db.artistCountries).get())
        if (c.country != null) c.artistKey: c.country!.toUpperCase(),
    };
    if (byKey.isEmpty) return [];
    final perCountry = <String, int>{};
    for (final a in await _grouped(
      "SELECT t.artist AS v, COUNT(*) AS n FROM tracks t WHERE $_visible "
      "AND trim(COALESCE(t.artist, '')) <> '' GROUP BY t.artist",
      {_db.tracks},
    )) {
      final c = byKey[ArtistInfoRepository.keyOf(a.value)];
      if (c != null) perCountry.update(c, (o) => o + a.count, ifAbsent: () => a.count);
    }
    return [for (final e in perCountry.entries) ValueCount(e.key, e.value)];
  }
}
