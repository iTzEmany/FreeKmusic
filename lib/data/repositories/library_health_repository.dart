import 'dart:isolate';

import 'package:drift/drift.dart';

import '../../services/library/duplicate_finder.dart';
import '../db/app_database.dart';
import 'duplicate_repository.dart';

/// What the «Controllo della libreria» page counts. `unavailable` (streamed tracks gone from YouTube)
/// is not a database question: it is checked online on demand, see `stream_availability.dart`.
enum HealthCategory {
  noCover,
  noLyrics,
  missingTags,
  missing,
  broken,
  lowQuality,
  duplicates,
  unavailable,
}

/// Below this bitrate (kbps) a lossy file counts as low quality (R-353).
const kLowQualityKbps = 128;

class LibraryHealthCounts {
  const LibraryHealthCounts(this.counts);

  /// One entry per category checked; `unavailable` is absent until the user presses «Controlla».
  final Map<HealthCategory, int> counts;

  int get total => counts.values.fold(0, (a, b) => a + b);
}

/// What the page header shows: the SQL categories (no duplicate search, so it is quick), the library's
/// size and how many tracks are in at least one of them.
class HealthSummary {
  const HealthSummary(this.counts, {required this.library, required this.withProblem});

  final Map<HealthCategory, int> counts;
  final int library, withProblem;

  int get inOrder => library - withProblem;
}

/// SQL of each database category over the library's files (`kind` 0, not hidden). Only `missing` takes
/// missing files; the others skip them (nothing to enrich or read).
/// Missing tags: no artist, album, year or genre (title is never empty; R-347). Low quality: a lossy file
/// under [kLowQualityKbps] (a lossless one with a low reading is not a quality problem). Broken: the file is there but the
/// scanner could read no duration or the size is 0.
const _where = <HealthCategory, String>{
  HealthCategory.noCover: 'missing = 0 AND has_cover = 0',
  HealthCategory.noLyrics: "missing = 0 AND COALESCE(lyrics_plain, '') = '' AND COALESCE(lyrics_synced, '') = ''",
  HealthCategory.missingTags:
      "missing = 0 AND (COALESCE(artist, '') = '' OR COALESCE(album, '') = '' OR COALESCE(year, 0) = 0 OR COALESCE(genre, '') = '')",
  HealthCategory.missing: 'missing = 1',
  HealthCategory.broken:
      'missing = 0 AND (duration_ms <= 0 OR size_bytes <= 0)',
  HealthCategory.lowQuality:
      "missing = 0 AND bitrate_kbps > 0 AND bitrate_kbps < $kLowQualityKbps AND LOWER(format) NOT IN ('flac', 'wav', 'alac', 'aiff')",
};

const _base = 'kind = 0 AND ignored = 0';

class LibraryHealthRepository {
  LibraryHealthRepository(this._db);

  final AppDatabase _db;

  /// One table scan: the SQL categories plus the library's size and the tracks with any problem.
  Future<HealthSummary> summary() async {
    final cols = [
      for (final e in _where.entries) 'COALESCE(SUM(CASE WHEN ${e.value} THEN 1 END), 0) AS ${e.key.name}',
      'COUNT(*) AS n_all',
      'COALESCE(SUM(CASE WHEN ${_where.values.map((w) => '($w)').join(' OR ')} THEN 1 END), 0) AS n_bad',
    ];
    final row = await _db.customSelect('SELECT ${cols.join(', ')} FROM tracks WHERE $_base', readsFrom: {_db.tracks}).getSingle();
    return HealthSummary(
      {for (final c in _where.keys) c: row.data[c.name]! as int},
      library: row.data['n_all']! as int,
      withProblem: row.data['n_bad']! as int,
    );
  }

  /// One table scan for all the SQL categories, then the duplicate search in another isolate.
  Future<LibraryHealthCounts> counts() async {
    final out = <HealthCategory, int>{...(await summary()).counts};
    out[HealthCategory.duplicates] = (await _groups()).length;
    return LibraryHealthCounts(out);
  }

  /// The tracks of [c], by artist then title. `unavailable` is not a database category: empty here.
  Future<List<Track>> tracks(HealthCategory c) async {
    if (c == HealthCategory.duplicates) {
      return [for (final g in await duplicateGroups()) ...g];
    }
    final sql = _where[c];
    if (sql == null) return const [];
    return (_db.select(_db.tracks)
          ..where((t) => CustomExpression<bool>('$_base AND $sql'))
          ..orderBy([
            (t) => OrderingTerm.asc(t.artist),
            (t) => OrderingTerm.asc(t.title),
          ]))
        .get();
  }

  /// Groups of the same recording, best version first (the finder's own order).
  Future<List<List<Track>>> duplicateGroups() async {
    final groups = await _groups();
    final ids = {
      for (final g in groups)
        for (final m in g.members) m.id,
    };
    if (ids.isEmpty) return const [];
    final byId = {
      for (final t in await (_db.select(
        _db.tracks,
      )..where((t) => t.id.isIn(ids))).get())
        t.id: t,
    };
    return [
      for (final g in groups) [for (final m in g.members) ?byId[m.id]], // a row may vanish meanwhile
    ];
  }

  Future<List<DuplicateGroup>> _groups() async {
    final lib = await DuplicateRepository(_db).entries();
    return Isolate.run(() => findDuplicates(lib));
  }
}
