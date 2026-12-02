import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/library_health_repository.dart' show HealthCategory, HealthSummary;
import '../data/repositories/track_kinds.dart';
import '../services/library/track_file_sync.dart';
import '../services/tags/tag_writer.dart';
import 'better_version_providers.dart' show appTrashEntriesProvider;
import 'duplicate_providers.dart';
import 'library_health_providers.dart';
import 'library_providers.dart';
import 'online_providers.dart';
import 'track_ops.dart';

export '../data/repositories/library_health_repository.dart' show HealthSummary;

final healthSummaryProvider = FutureProvider<HealthSummary>(
  (ref) => ref.watch(libraryHealthRepositoryProvider).summary(),
);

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
  bool enrich(List<int> ids, {void Function()? onFinished}) =>
      _ref.read(enrichJobProvider.notifier).start(ids, onFinished: onFinished);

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
    _ref.invalidate(appTrashEntriesProvider);
  }
}

final libraryHealthOpsProvider = Provider<LibraryHealthOps>(LibraryHealthOps.new);
