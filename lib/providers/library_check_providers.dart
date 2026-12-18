import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/library_check_repository.dart';
import '../data/repositories/track_kinds.dart';
import '../data/library/duplicate_finder.dart';
import 'better_version_providers.dart' show appTrashEntriesProvider;
import 'database_providers.dart';
import 'duplicate_providers.dart';
import 'library_health_providers.dart'
    show AvailabilityStatus, streamAvailabilityProvider;
import 'online_providers.dart';
import 'review_providers.dart';
import 'second_opinion_providers.dart';
import 'track_ops.dart';

export '../data/repositories/library_check_repository.dart'
    show LibraryCheckSection;
export '../data/library/duplicate_finder.dart' show DuplicateGroup;
export 'library_health_providers.dart'
    show AvailabilityStatus, streamAvailabilityProvider;

final libraryCheckRepositoryProvider = Provider<LibraryCheckRepository>(
  (ref) => LibraryCheckRepository(ref.watch(databaseProvider)),
);

/// The sections whose rows are tracks of the library (the ones that make a track «not in order»).
const kCheckProblemSections = [
  LibraryCheckSection.nothingFound,
  LibraryCheckSection.noCover,
  LibraryCheckSection.noLyrics,
  LibraryCheckSection.missingTags,
  LibraryCheckSection.missing,
  LibraryCheckSection.broken,
  LibraryCheckSection.lowQuality,
];

/// Rows of one section. `unavailable` comes from the online check (only saved, visible rows still count).
final libraryCheckRowsProvider =
    FutureProvider.family<List<Track>, LibraryCheckSection>((ref, s) async {
      if (s == LibraryCheckSection.unavailable) {
        final repo = ref.watch(trackRepositoryProvider);
        return [
          for (final id in ref.watch(streamAvailabilityProvider).unavailable)
            if (await repo.getById(id) case final t? when t.saved && !t.ignored)
              t,
        ];
      }
      return ref.watch(libraryCheckRepositoryProvider).rows(s);
    });

/// One number per section; `duplicates` comes from `duplicateSearchProvider` (the screen adds it); `unavailable` is absent until the user presses «Controlla ora».
final libraryCheckCountsProvider =
    FutureProvider<Map<LibraryCheckSection, int>>((ref) async {
      final counts = await ref
          .watch(libraryCheckRepositoryProvider)
          .counts(withDuplicates: false);
      if (ref.watch(streamAvailabilityProvider).status !=
          AvailabilityStatus.done) {
        return counts;
      }
      final live = await ref.watch(
        libraryCheckRowsProvider(LibraryCheckSection.unavailable).future,
      );
      return {...counts, LibraryCheckSection.unavailable: live.length};
    });

/// «N di M in ordine»: a track with at least one problem counts once (a track may be in several sections).
typedef LibraryCheckSummary = ({int total, int withProblem});

final libraryCheckSummaryProvider = FutureProvider<LibraryCheckSummary>(
  (ref) => ref.watch(libraryCheckRepositoryProvider).summary(),
);

/// The summary only if a check already made one: Memoria and Settings show it
/// as a hint and must never start the scan themselves (235.2).
LibraryCheckSummary? libraryCheckSummaryIfAny(WidgetRef ref) =>
    ref.read(libraryCheckSummaryProvider.exists)
    ? ref.watch(libraryCheckSummaryProvider).value
    : null;

/// The actions of the screen. Each one only does the work; the screen calls [refresh] after it.
class LibraryCheckActions {
  LibraryCheckActions(this._ref);

  final Ref _ref;

  /// «Cerca tutti»: the manual enrichment job. False when another job runs.
  bool enrich(List<int> ids, {void Function()? onFinished}) =>
      _ref.read(enrichJobProvider.notifier).start(ids, onFinished: onFinished);

  /// «Riprova»: enrichment again, then the second opinion (the old Revisione retry).
  Future<bool> retry(Set<int> ids) async =>
      await _ref.read(reviewActionsProvider).retry(ids) ==
      ReviewRetryResult.started;

  /// «Va bene così» (nothing found online): the track leaves the section; [undismiss] brings it back.
  Future<void> dismiss(Set<int> ids) =>
      _ref.read(reviewActionsProvider).dismiss(ids);
  Future<void> undismiss(Set<int> ids) =>
      _ref.read(reviewActionsProvider).undismiss(ids);

  /// «Nascondi»: `ignored = 1`; «Brani nascosti» brings them back.
  Future<void> hide(Set<int> ids) =>
      _ref.read(trackOpsProvider).setIgnored(ids, true);

  /// «Rimuovi dalla libreria»: only a row whose file is gone (kind 0, missing) or a saved stream (kind 2).
  /// A row with its file is never touched. Returns how many left.
  Future<int> remove(List<Track> rows) async {
    final ops = _ref.read(trackOpsProvider);
    final gone = [
      for (final t in rows)
        if (t.kind == kMusicKind && t.missing) t.id,
    ];
    final streams = [
      for (final t in rows)
        if (t.kind == kStreamKind) t,
    ];
    return await ops.deleteMissing(gone) +
        await ops.removeSavedStreams(streams);
  }

  /// «Unisci»: through the search notifier, so the merge is remembered and the duplicate files can be deleted.
  Future<void> merge(DuplicateGroup g, int keepId) =>
      _ref.read(duplicateSearchProvider.notifier).merge(g, keepId);

  Future<void> notDuplicates(DuplicateGroup g) =>
      _ref.read(duplicateSearchProvider.notifier).notDuplicates(g);

  /// On opening: the same-size file hashing + grouping (so byte-identical copies group), and the second
  /// opinion on the tracks the old Revisione listed (never checked ones only; the job skips the rest).
  Future<void> onOpen() => Future.wait([
    _ref.read(duplicateSearchProvider.notifier).start(),
    _secondOpinion(),
  ]);

  Future<void> _secondOpinion() async {
    if (_ref.read(enrichJobProvider).running) return;
    final repo = _ref.read(libraryCheckRepositoryProvider);
    final ids = {
      for (final s in const [
        LibraryCheckSection.nothingFound,
        LibraryCheckSection.noLyrics,
        LibraryCheckSection.noCover,
        LibraryCheckSection.missingTags,
      ])
        for (final t in await repo.rows(s)) t.id,
    };
    await _ref.read(secondOpinionJobProvider.notifier).run(ids.toList());
  }

  /// Everything that depends on the library's state, after an action.
  void refresh() {
    _ref.invalidate(libraryCheckCountsProvider);
    _ref.invalidate(libraryCheckRowsProvider);
    _ref.invalidate(libraryCheckSummaryProvider);
    _ref.invalidate(appTrashEntriesProvider);
  }
}

final libraryCheckActionsProvider = Provider<LibraryCheckActions>(
  LibraryCheckActions.new,
);
