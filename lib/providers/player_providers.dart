import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import 'youtube_providers.dart' show downloadIndexProvider;
import 'database_providers.dart';
import 'jam_providers.dart' show jamProvider;
import 'player_controller.dart';
import 'player_streams.dart';
import 'queue_tracks.dart';
import 'settings_providers.dart';
import 'smart_search_providers.dart' show sourceCooldownProvider;
import 'list_shuffle_providers.dart';
import 'shuffle_plus_providers.dart' show plusAllowedNow, karaokeOriginalProvider, karaokeSwapProvider, similarFillProvider;
import 'suggestion_log_provider.dart';

export '../data/play_context_kind.dart';
export 'player_controller.dart' show MixItem, PlayerController;

/// The queue that played last, when nothing plays (D-364): how many songs and
/// the one it would start with.
typedef LastQueue = ({int count, Track first});

final playerControllerProvider = Provider<PlayerController>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  final c = PlayerController(
    handler,
    ref.watch(playbackPersistenceProvider),
    shufflePlus: () => ref.read(settingsProvider).shufflePlus,
    setShufflePlus: (on) => ref
        .read(settingsProvider.notifier)
        .update((c) => c.copyWith(shufflePlus: on)),
    jamActive: () => ref.read(jamProvider).active,
    addToJam: ref.read(jamProvider.notifier).addLibraryIds,
    jamQueueFullNow: () => ref.read(jamProvider.notifier).queueFull,
    addOnlineToJam: (r) => ref.read(jamProvider.notifier).addOnline(r),
    plusBlock: (ids) => plusAllowedNow(ref, ids: ids),
    listMode: (key) => ref.read(listShuffleProvider(key)),
    setListMode: (key, m) => ref.read(listShuffleProvider(key).notifier).set(m),
    onSuggested: (r, seed) =>
        ref.read(suggestionLogProvider).addSuggestion(r, seed),
    similarFill: ref.read(similarFillProvider),
    karaokeOriginal: ref.read(karaokeOriginalProvider),
    karaokeSwap: ref.read(karaokeSwapProvider),
    karaokeCooldown: ref.read(sourceCooldownProvider),
    libraryMatchIdOf: ref.read(libraryMatchIdProvider),
    libraryIdOf: (r) async {
      final path = await (await ref.read(downloadIndexProvider.future))
          .existingPathFor(r.id, source: r.source);
      return path == null
          ? null
          : ref.read(trackRepositoryProvider).idForPath(path);
    },
  );
  // A genre page's mode follows what the user does to the player's while its queue plays.
  final shuffle = handler.playbackState.map((s) => s.shuffleMode).distinct().listen((_) => c.followShuffle());
  ref.listen(settingsProvider.select((s) => s.shufflePlus), (_, _) => c.followShuffle());
  ref.onDispose(shuffle.cancel);
  ref.onDispose(c.dispose);
  return c;
});

/// Is the list [key] the one playing now? (The Home's key survives a restart, D-767.)
final listPlayingProvider = Provider.autoDispose.family<bool, Object>((
  ref,
  key,
) {
  final c = ref.watch(playerControllerProvider);
  final sub = ref
      .watch(audioHandlerProvider)
      .queueChanges
      .listen((_) => ref.invalidateSelf());
  ref.onDispose(sub.cancel);
  return c.isPlayingList(key);
});

/// The song whose similar songs fill the queue, and whether the first block
/// is still on its way; null when no such session runs.
final similarSeedProvider = Provider<({String title, bool loading})?>((ref) {
  final c = ref.watch(playerControllerProvider);
  void changed() => ref.invalidateSelf();
  c.similarTitle.addListener(changed);
  c.similarLoading.addListener(changed);
  ref.onDispose(() {
    c.similarTitle.removeListener(changed);
    c.similarLoading.removeListener(changed);
  });
  final t = c.similarTitle.value;
  return t == null ? null : (title: t, loading: c.similarLoading.value);
});

/// The queue that ended and stays in the player, for the empty states (D-364):
/// null when there is none. Read again whenever the current track changes.
final lastQueueProvider = FutureProvider.autoDispose<LastQueue?>((ref) async {
  ref.watch(currentTrackProvider);
  final h = ref.watch(audioHandlerProvider);
  final ids = h.queueIds;
  if (ids.isEmpty) return null;
  final first = await queueTracks(
    [ids.first],
    ref.watch(trackRepositoryProvider),
    h.online,
  );
  return first.isEmpty ? null : (count: ids.length, first: first.first);
});


class VolumeNotifier extends Notifier<double> {
  double _beforeMute = 1.0;

  @override
  double build() {
    final sub = ref
        .read(audioHandlerProvider)
        .volumeRequests
        .listen((v) => set(v.clamp(0.0, 1.0)));
    ref.onDispose(sub.cancel);
    return ref.read(settingsStoreProvider).readPlayback().volume;
  }

  void set(double v) {
    state = v;
    ref.read(playerControllerProvider).setVolume(v);
  }

  void toggleMute() {
    if (state > 0) {
      _beforeMute = state;
      set(0);
    } else {
      set(_beforeMute <= 0 ? 1.0 : _beforeMute);
    }
  }
}

final volumeProvider = NotifierProvider<VolumeNotifier, double>(
  VolumeNotifier.new,
);

