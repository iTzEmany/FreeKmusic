import 'dart:isolate';

import 'package:drift/drift.dart';

import '../../services/library/duplicate_finder.dart';
import '../db/app_database.dart';
import '../settings/settings_store.dart';
import 'duplicate_repository.dart';
import 'light_tracks.dart';

/// The sections of «Controllo libreria» (D-861, F-1006/F-1010): one rule per problem, replacing
/// Revisione, Salute, Brani mancanti and Duplicati. See [LibraryCheckRepository] for the API.
///
/// Every query is over the library's files: `kind = 0` (shadow rows, kind 2, and episodes never count) and
/// `ignored = 0`; only `missing` takes missing files, the others skip them.
enum LibraryCheckSection {
  nothingFound,
  noCover,
  noLyrics,
  missingTags,
  missing,
  duplicates,
  broken,
  lowQuality,
  unavailable,
}

/// Below this bitrate (kbps) a lossy file counts as low quality (R-353).
const kLowQualityKbps = 128;

const _base = 'kind = 0 AND ignored = 0';

/// SQL of the sections that are a plain filter. Missing tags: no artist, album, year or genre (title is
/// never empty; R-347). Low quality: a lossy file under [kLowQualityKbps]. Broken: the file is there but
/// no duration could be read or the size is 0.
const _where = <LibraryCheckSection, String>{
  LibraryCheckSection.noCover: 'missing = 0 AND has_cover = 0',
  LibraryCheckSection.noLyrics: "missing = 0 AND COALESCE(lyrics_plain, '') = '' AND COALESCE(lyrics_synced, '') = ''",
  LibraryCheckSection.missingTags: "missing = 0 AND (COALESCE(artist, '') = '' OR COALESCE(album, '') = '' OR COALESCE(year, 0) = 0 OR COALESCE(genre, '') = '')",
  LibraryCheckSection.broken:
      'missing = 0 AND (duration_ms <= 0 OR size_bytes <= 0)',
  LibraryCheckSection.lowQuality:
      "missing = 0 AND bitrate_kbps > 0 AND bitrate_kbps < $kLowQualityKbps AND LOWER(format) NOT IN ('flac', 'wav', 'alac', 'aiff')",
};

/// Public API for the screen:
/// * [rows] `(section)` -> `Future<List<Track>>`: list rows (heavy texts are `''`/null) of every section but
///   `duplicates` and `unavailable` (empty: it is checked online on demand, see `stream_availability.dart`).
/// * [duplicates] `()` -> `Future<List<DuplicateGroup>>`: groups of the same recording, best first, without
///   the groups marked «Non sono duplicati». Members are [DupEntry] (id, path, title...); `group.key`
///   identifies a group for [markNotDuplicates].
/// * [counts] `()` -> `Future<Map<LibraryCheckSection, int>>`: one table scan plus the duplicate search;
///   `unavailable` is absent until the user presses «Controlla».
/// * [markNotDuplicates] `(group)`: the group is not offered again.
class LibraryCheckRepository {
  /// [detachedSql] is the ONE predicate that tells a row «detached» by «Rimuovi cartella» (phase 188): such
  /// a row is not a missing file. shortcut: no detached state exists yet, so the default matches nothing;
  /// phase 188 sets the real predicate here (one place, used by the `missing` rows and count).
  LibraryCheckRepository(this._db, this._settings, {String detachedSql = '0'})
    : _detached = detachedSql;

  final AppDatabase _db;
  final SettingsStore _settings;
  final String _detached;

  /// `notDuplicates` and `reviewDismissed` still live in preferences until phase 190 (schema v29).
  String _sql(LibraryCheckSection s) => switch (s) {
    LibraryCheckSection.missing => 'missing = 1 AND NOT ($_detached)',
    // enrichment found nothing; «va bene così» rows are left out. Ids are ints: safe to inline.
    LibraryCheckSection.nothingFound => () {
      final dismissed = _settings.readReviewDismissed();
      return 'missing = 0 AND enrich_status = 2'
          '${dismissed.isEmpty ? '' : ' AND id NOT IN (${dismissed.join(',')})'}';
    }(),
    _ => _where[s] ?? '0',
  };

  Future<List<Track>> rows(LibraryCheckSection s) async {
    if (s == LibraryCheckSection.duplicates ||
        s == LibraryCheckSection.unavailable) {
      return const [];
    }
    return lightSelect(
      _db,
      _db.select(_db.tracks)
        ..where((t) => CustomExpression<bool>('$_base AND ${_sql(s)}'))
        ..orderBy([
          if (s == LibraryCheckSection.missing)
            (t) => OrderingTerm.asc(t.path)
          else if (s == LibraryCheckSection.nothingFound)
            (t) => OrderingTerm(expression: t.title.collate(Collate.noCase))
          else ...[
            (t) => OrderingTerm.asc(t.artist),
            (t) => OrderingTerm.asc(t.title),
          ],
        ]),
    ).get();
  }

  /// [withDuplicates] false skips the duplicate search (the screen gets that number from `duplicateSearchProvider`).
  Future<Map<LibraryCheckSection, int>> counts({bool withDuplicates = true}) async {
    const filters = [
      LibraryCheckSection.nothingFound,
      LibraryCheckSection.noCover,
      LibraryCheckSection.noLyrics,
      LibraryCheckSection.missingTags,
      LibraryCheckSection.missing,
      LibraryCheckSection.broken,
      LibraryCheckSection.lowQuality,
    ];
    final cols = [
      for (final s in filters)
        'COALESCE(SUM(CASE WHEN ${_sql(s)} THEN 1 END), 0) AS ${s.name}',
    ];
    final row = await _db
        .customSelect(
          'SELECT ${cols.join(', ')} FROM tracks WHERE $_base',
          readsFrom: {_db.tracks},
        )
        .getSingle();
    return {
      for (final s in filters) s: row.data[s.name]! as int,
      if (withDuplicates) LibraryCheckSection.duplicates: (await duplicates()).length,
    };
  }

  /// «N di M in ordine»: the library's files (same base as the sections, missing ones included) and how many
  /// are in at least one problem section (a track in several counts once). Duplicates are not a track filter.
  Future<({int total, int withProblem})> summary() async {
    const probs = [
      LibraryCheckSection.nothingFound,
      LibraryCheckSection.noCover,
      LibraryCheckSection.noLyrics,
      LibraryCheckSection.missingTags,
      LibraryCheckSection.missing,
      LibraryCheckSection.broken,
      LibraryCheckSection.lowQuality,
    ];
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS n_all, COALESCE(SUM(CASE WHEN ${probs.map((s) => '(${_sql(s)})').join(' OR ')} THEN 1 END), 0) AS n_bad '
          'FROM tracks WHERE $_base',
          readsFrom: {_db.tracks},
        )
        .getSingle();
    return (total: row.data['n_all']! as int, withProblem: row.data['n_bad']! as int);
  }

  /// F-1010: the search uses the fingerprints (SHA-256) already stored by earlier searches, it never reads
  /// the files, and drops the groups marked «Non sono duplicati» (same key as the old screen). The grouping
  /// runs in another isolate.
  Future<List<DuplicateGroup>> duplicates() async {
    final lib = await DuplicateRepository(_db).entries();
    final groups = await Isolate.run(() => findDuplicates(lib));
    final no = _settings.readNotDuplicates();
    return [
      for (final g in groups)
        if (!no.contains(g.key)) g,
    ];
  }

  Future<void> markNotDuplicates(DuplicateGroup g) =>
      _settings.writeNotDuplicates({..._settings.readNotDuplicates(), g.key});
}
