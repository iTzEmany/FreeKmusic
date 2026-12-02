import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/library_health_repository.dart';
import '../data/repositories/track_kinds.dart';
import '../services/library/stream_availability.dart';
import '../services/online/youtube_service.dart';
import '../services/stream/stream_key.dart';
import 'database_providers.dart';
import 'youtube_providers.dart';

export '../data/repositories/library_health_repository.dart'
    show HealthCategory, LibraryHealthCounts;

final libraryHealthRepositoryProvider = Provider<LibraryHealthRepository>(
  (ref) => LibraryHealthRepository(ref.watch(databaseProvider)),
);

/// Counts of the problems, computed off the UI thread (duplicates in an isolate); invalidate it after an action.
/// `unavailable` is added from [streamAvailabilityProvider] once checked.
final libraryHealthCountsProvider = FutureProvider<LibraryHealthCounts>((
  ref,
) async {
  final base = await ref.watch(libraryHealthRepositoryProvider).counts();
  final av = ref.watch(streamAvailabilityProvider);
  if (av.status != AvailabilityStatus.done) return base;
  // Same rows as the list: a hidden or removed one is no longer a problem (R-350).
  final live = await ref.watch(
    libraryHealthTracksProvider(HealthCategory.unavailable).future,
  );
  return LibraryHealthCounts({
    ...base.counts,
    HealthCategory.unavailable: live.length,
  });
});

/// The tracks of one category; `unavailable` comes from the online check.
final libraryHealthTracksProvider =
    FutureProvider.family<List<Track>, HealthCategory>((ref, c) async {
      if (c == HealthCategory.unavailable) {
        final ids = ref.watch(streamAvailabilityProvider).unavailable;
        final repo = ref.watch(trackRepositoryProvider);
        return [
          for (final id in ids)
            if (await repo.getById(id) case final t? when t.saved && !t.ignored) t,
        ];
      }
      return ref.watch(libraryHealthRepositoryProvider).tracks(c);
    });

final libraryHealthDuplicatesProvider = FutureProvider<List<List<Track>>>(
  (ref) => ref.watch(libraryHealthRepositoryProvider).duplicateGroups(),
);

enum AvailabilityStatus { notChecked, checking, done }

class AvailabilityState {
  const AvailabilityState({
    this.status = AvailabilityStatus.notChecked,
    this.done = 0,
    this.total = 0,
    this.unavailable = const [],
    this.stoppedByLimit = false,
  });

  final AvailabilityStatus status;
  final int done, total;
  final List<int> unavailable;

  /// A 429 cut the last run short: the answer is partial.
  final bool stoppedByLimit;
}

/// Asks YouTube for the stream address of a saved stream row and stops right there (no download).
final streamResolverProvider = Provider<Future<void> Function(int id)>((ref) {
  final yt = ref.watch(youtubeServiceProvider);
  final tracks = ref.watch(trackRepositoryProvider);
  return (id) async {
    final row = await tracks.getById(id);
    final key = row == null ? null : keyOfStreamPath(row.path);
    if (row == null || key == null) return;
    final cancel = CancelToken();
    final tmp = await Directory.systemTemp.createTemp('hc-');
    try {
      await for (final e in yt.download(
        streamResultOfRow(key, row),
        tmp,
        cancel: cancel,
        options: const DownloadOptions(emitStreamUrl: true),
      )) {
        if (e.streamUrl != null) {
          cancel.cancel('checked');
          break;
        }
      }
    } finally {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    }
  };
});

class StreamAvailabilityNotifier extends Notifier<AvailabilityState> {
  StreamAvailability? _run;
  bool _cancelled = false;

  @override
  AvailabilityState build() => const AvailabilityState();

  /// Stops the running check after the current request; the page goes back to «not checked».
  void cancel() {
    _cancelled = true;
    _run?.cancel();
  }

  /// «Controlla»: the saved streamed tracks, in series, 1 s apart; the result stays in memory.
  Future<void> check() async {
    if (state.status == AvailabilityStatus.checking) return;
    _cancelled = false;
    state = const AvailabilityState(status: AvailabilityStatus.checking); // before any await: no double start
    final rows = await ref
        .read(databaseProvider)
        .customSelect(
          'SELECT id FROM tracks WHERE kind = $kStreamKind AND saved = 1 AND ignored = 0 AND missing = 0',
          readsFrom: {ref.read(databaseProvider).tracks},
        )
        .get();
    final ids = [for (final r in rows) r.data['id']! as int];
    state = AvailabilityState(
      status: AvailabilityStatus.checking,
      total: ids.length,
    );
    if (_cancelled) {
      state = const AvailabilityState();
      return;
    }
    final run = _run = StreamAvailability(resolve: ref.read(streamResolverProvider));
    final res =
        await run
            .check(
              ids,
              onProgress: (d, t) => state = AvailabilityState(
                status: AvailabilityStatus.checking,
                done: d,
                total: t,
              ),
            );
    _run = null;
    if (_cancelled) {
      state = const AvailabilityState();
      return;
    }
    state = AvailabilityState(
      status: AvailabilityStatus.done,
      done: ids.length,
      total: ids.length,
      unavailable: res.unavailable,
      stoppedByLimit: res.stoppedByLimit,
    );
  }
}

final streamAvailabilityProvider =
    NotifierProvider<StreamAvailabilityNotifier, AvailabilityState>(
      StreamAvailabilityNotifier.new,
    );
