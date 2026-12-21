import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/repositories/home_sections.dart';
import '../data/repositories/library_entries.dart' show PlaylistEntry;
import '../data/repositories/library_queries.dart';
import 'daylist_providers.dart';
import 'library_providers.dart';
import 'player_providers.dart';
import 'player_streams.dart' show currentTrackProvider, playContextProvider, queueProvider;
import 'radio_providers.dart';

final lastPlaysProvider = StreamProvider.autoDispose<List<LastPlay>>(
  (ref) => ref.watch(libraryQueriesProvider).watchLastPlayPerContext(),
);

/// The items of «Riprendi» before the reached position of albums and playlists is known.
final _baseResumeItemsProvider = Provider.autoDispose<List<ResumeItem>>((ref) {
  final source = ref.watch(playContextProvider);
  return recentResumeItems(
    current: ref.watch(currentTrackProvider).value,
    queue: ref.watch(queueProvider).value ?? const [],
    queueKind: source?.kind,
    plays: [
      for (final p in ref.watch(lastPlaysProvider).value ?? const <LastPlay>[])
        (
          kind: PlayContextKind.fromIndex(p.context),
          track: p.track,
          at: p.at,
          name: p.contextName,
          uuid: p.contextUuid,
        ),
    ],
    resumable: ref.watch(resumableTracksProvider).value ?? const [],
    entries: ref.watch(recentEntriesProvider),
    radios: ref.watch(savedRadiosProvider).value ?? const [],
    // The daylist card of Home already says it (F-17).
    daylist: ref.watch(daylistVisibleProvider)?.result.tooFew ?? true,
  );
});

/// Per album/playlist item of [_baseResumeItemsProvider] (key `kind+id`): the fraction of the list
/// reached by its latest played track. Read-only; an error is logged and leaves the ring empty.
final _reachedProvider = FutureProvider.autoDispose<Map<String, double>>((ref) async {
  final out = <String, double>{};
  for (final i in ref.watch(_baseResumeItemsProvider)) {
    final e = i.entry, id = i.lastTrackId;
    if (e == null || id == null || e.count <= 0) continue;
    try {
      final q = ref.read(libraryQueriesProvider);
      final n = e is PlaylistEntry
          ? await q.reachedIndexInPlaylist(e.playlist.playlist.id, id)
          : await q.reachedIndexInAlbum(e.id, id);
      out['${e.kind.name}${e.id}'] = (n / e.count).clamp(0.0, 1.0);
    } catch (err, st) {
      AppLog.e('resume: reached position failed', err, st);
    }
  }
  return out;
});

/// Home «Riprendi» (phone and desktop): the latest distinct things played, mixed (D-725).
final resumeItemsProvider = Provider.autoDispose<List<ResumeItem>>((ref) {
  final reached = ref.watch(_reachedProvider).value ?? const <String, double>{};
  return [
    for (final i in ref.watch(_baseResumeItemsProvider))
      i.entry == null || i.progress != null
          ? i
          : i.withProgress(reached['${i.entry!.kind.name}${i.entry!.id}'] ?? 0),
  ];
});
