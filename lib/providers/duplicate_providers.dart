import 'dart:io';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/files/file_hash.dart';
import '../core/platform.dart';
import '../data/db/app_database.dart';
import '../data/repositories/duplicate_repository.dart';
import '../data/repositories/not_duplicate_repository.dart';
import '../services/android/media_deleter.dart';
import '../services/library/duplicate_cleanup.dart';
import '../data/library/duplicate_finder.dart';
import '../services/library/file_hasher.dart';
import '../services/library/track_deleter.dart';
import 'database_providers.dart';
import 'cache_for.dart';

final duplicateRepositoryProvider = Provider<DuplicateRepository>(
  (ref) => DuplicateRepository(ref.watch(databaseProvider)),
);

/// Reads a file's SHA-256; tests replace it.
final duplicateHasherProvider = Provider<FileHasher>((ref) => sha256OfFileInIsolate);

/// Deletes one file; null = the real `File.delete`. Tests replace it.
final duplicateDeleterProvider = Provider<FileDeleter?>((ref) => null);

/// For the files `File.delete` was refused (Android 11+: not created by the
/// app): one system dialog for all of them. Null where there is none.
final duplicatePlatformDeleterProvider = Provider<PlatformDeleter?>(
  (ref) => isAndroid ? deleteWithSystemDialog : null,
);

typedef DuplicateGrouper = Future<List<DuplicateGroup>> Function(
  List<DupEntry> lib,
  Map<int, String> hashes,
);

/// Grouping runs in another isolate: at 50 000 tracks it is not instant.
final duplicateGrouperProvider = Provider<DuplicateGrouper>(
  (ref) =>
      (lib, hashes) => Isolate.run(() => findDuplicates(lib, hashes: hashes)),
);

enum DuplicatePhase { idle, reading, hashing, grouping, done, failed }

/// A merge done in this session: its duplicate files can still be deleted.
class MergedDuplicates {
  const MergedDuplicates(this.keeper, this.dropped);

  final DupEntry keeper;
  final List<DupEntry> dropped;

  int get bytes => dropped.fold(0, (n, e) => n + e.sizeBytes);
}

/// [DeleteReport] plus the files left alone because the library changed after the merge.
class MergedDeleteReport extends DeleteReport {
  MergedDeleteReport({
    required super.deleted,
    required super.failed,
    required super.skipped,
    required this.kept,
  });

  /// The song is visible again (or its row changed), or the copy kept in its place is gone.
  final List<DupEntry> kept;
}

class DuplicateSearchState {
  const DuplicateSearchState({
    this.phase = DuplicatePhase.idle,
    this.done = 0,
    this.total = 0,
    this.groups = const [],
    this.merged = const [],
  });

  final DuplicatePhase phase;
  final int done, total;
  final List<DuplicateGroup> groups;
  final List<MergedDuplicates> merged;

  bool get running =>
      phase == DuplicatePhase.reading ||
      phase == DuplicatePhase.hashing ||
      phase == DuplicatePhase.grouping;

  DuplicateSearchState copyWith({
    DuplicatePhase? phase,
    int? done,
    int? total,
    List<DuplicateGroup>? groups,
    List<MergedDuplicates>? merged,
  }) => DuplicateSearchState(
    phase: phase ?? this.phase,
    done: done ?? this.done,
    total: total ?? this.total,
    groups: groups ?? this.groups,
    merged: merged ?? this.merged,
  );
}

class DuplicateSearchNotifier extends Notifier<DuplicateSearchState> {
  bool _cancelled = false;

  @override
  DuplicateSearchState build() => const DuplicateSearchState();

  /// Finds the duplicates: reads the light entries, hashes the files that
  /// share a size with another (cached hashes are reused), then groups.
  Future<void> start() async {
    if (state.running) return;
    _cancelled = false;
    state = DuplicateSearchState(
      phase: DuplicatePhase.reading,
      merged: state.merged,
    );
    try {
      final repo = ref.read(duplicateRepositoryProvider);
      final entries = await repo.entries();
      if (!ref.mounted) return; // the screen was left while it ran
      state = state.copyWith(
        phase: DuplicatePhase.hashing,
        total: hashCandidates(entries).length,
      );
      final hashes = await hashDuplicateCandidates(
        entries,
        hasher: ref.read(duplicateHasherProvider),
        onProgress: (d, t) {
          if (ref.mounted) state = state.copyWith(done: d, total: t);
        },
        isCancelled: () => _cancelled,
      );
      // Even a partial pass is worth keeping: the next one skips those files.
      await repo.saveHashes(hashes);
      if (!ref.mounted) return;
      if (_cancelled) {
        state = DuplicateSearchState(merged: state.merged);
        return;
      }
      state = state.copyWith(phase: DuplicatePhase.grouping);
      final groups = await ref.read(duplicateGrouperProvider)(entries, hashes);
      if (!ref.mounted) return;
      final pairs = await ref.read(notDuplicateRepositoryProvider).pairs();
      if (!ref.mounted) return;
      state = state.copyWith(
        phase: DuplicatePhase.done,
        groups: [
          for (final g in groups)
            if (!NotDuplicateRepository.isDismissed([for (final m in g.members) m.id], pairs)) g,
        ],
      );
    } on Object catch (e, st) {
      AppLog.e('duplicate search failed', e, st);
      if (!ref.mounted) return;
      state = DuplicateSearchState(
        phase: DuplicatePhase.failed,
        merged: state.merged,
      );
    }
  }

  void cancel() => _cancelled = true;

  /// Merges [g] into [keepId]; the others are hidden and their data moves.
  Future<void> merge(DuplicateGroup g, int keepId) async {
    final keeper = g.members.firstWhere((m) => m.id == keepId);
    final dropped = [
      for (final m in g.members)
        if (m.id != keepId) m,
    ];
    await ref.read(duplicateRepositoryProvider).merge(keepId, [
      for (final d in dropped) d.id,
    ]);
    state = state.copyWith(
      groups: [
        for (final x in state.groups)
          if (x.key != g.key) x,
      ],
      merged: [...state.merged, MergedDuplicates(keeper, dropped)],
    );
  }

  /// Merges every byte-for-byte group into its proposed track.
  Future<int> mergeAllExact() async {
    var n = 0;
    for (final g in [
      for (final x in state.groups)
        if (x.exact) x,
    ]) {
      await merge(g, g.proposed.id);
      n++;
    }
    return n;
  }

  /// «Not duplicates»: the group is not offered again (until its members change).
  Future<void> notDuplicates(DuplicateGroup g) async {
    await ref.read(notDuplicateRepositoryProvider).dismiss([for (final m in g.members) m.id]);
    state = state.copyWith(
      groups: [
        for (final x in state.groups)
          if (x.key != g.key) x,
      ],
    );
  }

  /// Whether [drop]'s file may still go, by the library as it is now (the merge may be old: «Brani nascosti»
  /// brings a copy back). Never when the song is visible, its row changed, the kept copy is not there any
  /// more, or a visible copy of the group is that same file.
  Future<bool> _mayDelete(MergedDuplicates m, DupEntry drop) async {
    final tracks = ref.read(trackRepositoryProvider);
    final row = await tracks.getById(drop.id);
    if (row == null || !row.ignored || row.path != drop.path) return false;
    final keeper = await tracks.getById(m.keeper.id);
    if (keeper == null || keeper.ignored || keeper.missing || !await File(keeper.path).exists()) return false;
    final file = await _realPath(drop.path);
    for (final other in [m.keeper, ...m.dropped]) {
      final t = await tracks.getById(other.id);
      if (t != null && !t.ignored && await _realPath(t.path) == file) return false;
    }
    return true;
  }

  Future<String> _realPath(String path) async {
    try {
      return await File(path).resolveSymbolicLinks();
    } on FileSystemException {
      return path; // gone already
    }
  }

  /// The files «delete the files too» would delete right now.
  Future<List<DupEntry>> deletableFiles() async => [
    for (final m in state.merged)
      for (final d in m.dropped)
        if (await _mayDelete(m, d)) d,
  ];

  /// Deletes from disk the files left by the merges of this session, then
  /// forgets their (hidden) library rows. The library is read again before each
  /// file. One file failing does not stop the others; the report says what
  /// happened to each.
  Future<MergedDeleteReport> deleteMergedFiles({FileDeleter? deleter}) async {
    final deleted = <DupEntry>[];
    final failed = <DupEntry, String>{};
    final skipped = <DupEntry>[];
    final kept = <DupEntry>[];
    final owner = <DupEntry, MergedDuplicates>{};
    final use = deleter ?? ref.read(duplicateDeleterProvider);
    for (final m in state.merged) {
      for (final d in m.dropped) {
        owner[d] = m;
        if (!await _mayDelete(m, d)) {
          kept.add(d);
          continue;
        }
        final r = use == null
            ? await deleteDuplicateFiles(m.keeper, [d])
            : await deleteDuplicateFiles(m.keeper, [d], deleter: use);
        deleted.addAll(r.deleted);
        failed.addAll(r.failed);
        skipped.addAll(r.skipped);
      }
    }
    final platform = ref.read(duplicatePlatformDeleterProvider);
    final retry = [
      for (final d in failed.keys)
        if (await _mayDelete(owner[d]!, d)) d,
    ];
    if (platform != null && retry.isNotEmpty) {
      try {
        await platform([for (final d in retry) d.path]);
      } on Object catch (e, st) {
        AppLog.w('platform delete of duplicates failed', e, st);
      }
      for (final d in retry) {
        if (!await File(d.path).exists()) {
          failed.remove(d);
          deleted.add(d);
        }
      }
    }
    final tracks = ref.read(trackWriteRepositoryProvider);
    for (final d in deleted) {
      await tracks.deleteTrack(d.id);
    }
    state = state.copyWith(merged: const []);
    return MergedDeleteReport(deleted: deleted, failed: failed, skipped: skipped, kept: kept);
  }
}

final duplicateSearchProvider =
    NotifierProvider<DuplicateSearchNotifier, DuplicateSearchState>(
      DuplicateSearchNotifier.new,
    );

/// The files «delete the files too» would delete now; looked up again after a merge, a restore or a delete,
/// not at every rebuild.
final deletableMergedProvider = FutureProvider.autoDispose<List<DupEntry>>((ref) async {
  final merged = ref.watch(duplicateSearchProvider.select((s) => s.merged));
  if (merged.isEmpty) return const [];
  ref.watch(hiddenTracksProvider.select((v) => v.value?.map((t) => t.id).join(',')));
  try {
    return await ref.read(duplicateSearchProvider.notifier).deletableFiles();
  } on Object catch (e, st) {
    AppLog.e('looking for deletable duplicate files failed', e, st);
    rethrow;
  }
});

/// Tracks hidden by a merge, for «Brani nascosti».
final hiddenTracksProvider = StreamProvider.autoDispose<List<Track>>(
  (ref) => ref.watch(trackRepositoryProvider).watchIgnored(),
  retry: shortRetry,
);
