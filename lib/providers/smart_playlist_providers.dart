import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import 'database_providers.dart';
import 'playlist_delete_providers.dart';
import 'cache_for.dart';

/// One random order per run of the app: a «random» smart playlist keeps its
/// order while something else changes, and reshuffles at the next start.
final sessionSeed = Random().nextInt(1 << 30);

final smartPlaylistsProvider = StreamProvider<List<SmartPlaylist>>((ref) {
  final pending = ref.watch(pendingPlaylistDeletesProvider);
  return ref.watch(smartPlaylistRepositoryProvider).watchAll().map((all) => [
    for (final p in all)
      if (!pending.contains(PlaylistRef(PlaylistKind.smart, p.id))) p,
  ]);
});

final smartPlaylistProvider = StreamProvider.autoDispose.family<SmartPlaylist?, int>(
  (ref, id) {
    ref.cacheFor(kFamilyCache);
    return ref.watch(smartPlaylistRepositoryProvider).watch(id);
  });

/// The tracks of smart playlist [id], recomputed when its rules or the library
/// change.
// Not autoDispose: read once through `.future` outside widgets (offline, menu).
// So smartPlaylistProvider(id) it watches also lives for the session.
final smartTracksProvider = StreamProvider.family<List<Track>, int>((ref, id) {
  final p = ref.watch(smartPlaylistProvider(id)).value;
  if (p == null) return const Stream.empty();
  return ref
      .watch(smartPlaylistRepositoryProvider)
      .watchTracks(p, randomSeed: sessionSeed);
});
