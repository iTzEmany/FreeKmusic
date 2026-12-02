import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/library_health_repository.dart' show HealthCategory, kLowQualityKbps;
import '../data/repositories/track_kinds.dart';
import '../services/library/track_file_sync.dart';
import '../services/tags/tag_writer.dart';
import 'database_providers.dart';
import 'duplicate_providers.dart';
import 'library_health_providers.dart';
import 'library_providers.dart';
import 'online_providers.dart';
import 'track_ops.dart';

/// What the «Controllo della libreria» header shows: the SQL categories (no duplicate search, so it is
/// quick), the library's size and how many tracks are in at least one of them.
class HealthSummary {
  const HealthSummary(this.counts, {required this.library, required this.withProblem});

  final Map<HealthCategory, int> counts;
  final int library, withProblem;

  int get inOrder => library - withProblem;
}

// shortcut: these conditions repeat the ones of LibraryHealthRepository (private there); merge them if a category changes.
const _problem = <HealthCategory, String>{
  HealthCategory.noCover: 'missing = 0 AND has_cover = 0',
  HealthCategory.noLyrics: "missing = 0 AND COALESCE(lyrics_plain, '') = '' AND COALESCE(lyrics_synced, '') = ''",
  HealthCategory.missingTags: "missing = 0 AND (COALESCE(artist, '') = '' OR COALESCE(album, '') = '')",
  HealthCategory.missing: 'missing = 1',
  HealthCategory.broken: 'missing = 0 AND (duration_ms <= 0 OR size_bytes <= 0)',
  HealthCategory.lowQuality: 'missing = 0 AND bitrate_kbps > 0 AND bitrate_kbps < $kLowQualityKbps',
};

final healthSummaryProvider = FutureProvider<HealthSummary>((ref) async {
  final db = ref.watch(databaseProvider);
  final cols = [
    for (final e in _problem.entries) 'COALESCE(SUM(CASE WHEN ${e.value} THEN 1 END), 0) AS ${e.key.name}',
    'COUNT(*) AS n_all',
    'COALESCE(SUM(CASE WHEN ${_problem.values.map((w) => '($w)').join(' OR ')} THEN 1 END), 0) AS n_bad',
  ];
  final row = await db
      .customSelect(
        'SELECT ${cols.join(', ')} FROM tracks WHERE kind = $kMusicKind AND ignored = 0',
        readsFrom: {db.tracks},
      )
      .getSingle();
  return HealthSummary(
    {for (final c in _problem.keys) c: row.data[c.name]! as int},
    library: row.data['n_all']! as int,
    withProblem: row.data['n_bad']! as int,
  );
});

/// The rows of one category as the page lists them. A streamed row that was already taken off the library
/// (`saved` off) is no longer a problem, so it drops out of `unavailable` at once.
final healthListProvider = FutureProvider.family<List<Track>, HealthCategory>((ref, c) async {
  final rows = await ref.watch(libraryHealthTracksProvider(c).future);
  return c == HealthCategory.unavailable ? [for (final t in rows) if (t.saved) t] : rows;
});

/// The actions of the page. Each one only does the work: the screen refreshes the counts after it.
class LibraryHealthOps {
  LibraryHealthOps(this._ref);

  final Ref _ref;

  /// Whether «Scrivi i tag nei file» does anything (the setting is on and «also in the file» is ticked).
  bool get writesTags => _ref.read(trackEditorProvider).writesFiles;

  /// «Arricchisci»: the manual enrichment job; what the user typed or picked (D-117, D-121) is never replaced.
  /// False when another job runs.
  bool enrich(List<int> ids) => _ref.read(enrichJobProvider.notifier).start(ids);

  /// Hidden (`ignored = 1`): the rows stay, «Brani nascosti» brings them back.
  Future<void> hide(Set<int> ids) => _ref.read(trackOpsProvider).setIgnored(ids, true);

  /// «Togli dalla libreria»: only a row whose file is gone (kind 0, missing) or a saved stream (kind 2). A row
  /// with its file is never touched. Returns how many left.
  Future<int> remove(List<Track> rows) async {
    final ops = _ref.read(trackOpsProvider);
    final gone = [for (final t in rows) if (t.kind == kMusicKind && t.missing) t.id];
    final streams = [for (final t in rows) if (t.kind == kStreamKind) t];
    return await ops.deleteMissing(gone) + await ops.removeSavedStreams(streams);
  }

  /// The tags of [rows] into their files; nothing at all (no writer call) when writing is off.
  Future<TagFileOutcome> writeTags(List<Track> rows) => _ref.read(trackEditorProvider).writeToFiles(
    rows,
    (t) => TagChanges(
      title: t.title,
      artist: t.artist,
      album: t.album,
      albumArtist: t.albumArtist,
      year: t.year,
      genre: t.genre,
      trackNumber: t.trackNumber,
    ),
  );

  /// «Tieni questo»: the user's data of the others moves to [keepId] and they are hidden.
  Future<void> keepOne(int keepId, List<int> dropIds) => _ref.read(duplicateRepositoryProvider).merge(keepId, dropIds);

  /// Everything that depends on the library's state, after an action.
  void refresh() {
    _ref.invalidate(healthSummaryProvider);
    _ref.invalidate(libraryHealthCountsProvider);
    _ref.invalidate(libraryHealthTracksProvider);
    _ref.invalidate(libraryHealthDuplicatesProvider);
  }
}

final libraryHealthOpsProvider = Provider<LibraryHealthOps>(LibraryHealthOps.new);
