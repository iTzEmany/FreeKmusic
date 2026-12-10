import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/platform.dart';
import '../data/repositories/track_kinds.dart';
import '../services/audio/codecore_audio_handler.dart' show CodecoreAudioHandler;
import '../services/audio/playable_finder.dart' show playableAmong;
import '../data/repositories/stream_key.dart' show keyOfStreamPath;
import '../core/online/yt_types.dart' show YtResult;
import '../services/files/media_publisher.dart';
import '../services/stream/stream_enrich_trigger.dart';
import '../services/stream/stream_cache.dart';
import '../services/stream/stream_preparer.dart';
import '../services/stream/stream_promoter.dart';
import 'database_providers.dart';
import 'library_providers.dart';
import 'settings_providers.dart';
import 'online_providers.dart';
import 'shuffle_plus_providers.dart' show networkProbeProvider;
import 'player_streams.dart' show audioHandlerProvider, currentShadowRowProvider, currentTrackProvider, onlineEntriesProvider, queueProvider;
import 'offline_lookup_provider.dart';
import 'youtube_providers.dart';
import '../data/repositories/stream_row_repository.dart';

/// Opened once in main (45.4); the limit follows the settings from 45.6.
final streamCacheProvider = Provider<StreamCache>((ref) =>
    throw StateError('streamCacheProvider must be overridden with an opened cache'));

/// Bytes the cache holds now; invalidate after anything that changes it.
final streamCacheUsedProvider = FutureProvider.autoDispose<int>((ref) async {
  final cache = ref.watch(streamCacheProvider);
  return cache.measure();
});

/// «Svuota»: empties the cache but for the [keep] keys (current track and
/// queue: the player still resolves them); then drops the shadow rows with no
/// plays that are left (rows with plays stay, D-81).
Future<void> clearStreamCache(StreamCache cache, StreamRowRepository streamRows, {Set<String> keep = const {}}) async {
  await cache.clear(keep: keep);
  await streamRows.deleteUnplayedStreamRows(keepKeys: keep);
}

/// [clearStreamCache] with the app's cache and tracks, for the settings tile.
final clearStreamCacheProvider = Provider<Future<void> Function(Set<String> keep)>((ref) =>
    (keep) => clearStreamCache(ref.read(streamCacheProvider), ref.read(streamRowRepositoryProvider), keep: keep));

void _applyLimit(StreamCache cache, int mb, void Function() done) {
  cache.limitBytes = mb * 1024 * 1024;
  // async I/O, never on the UI thread
  cache.evict().then((_) => done()).catchError((Object e, StackTrace st) => AppLog.w('stream cache: evict failed', e, st));
}

final streamPreparerProvider = Provider<StreamPreparer>((ref) {
  final cache = ref.watch(streamCacheProvider);
  void used() => ref.invalidate(streamCacheUsedProvider);
  cache.keepLonger = ref.read(streamRowRepositoryProvider).favoriteStreamKeys;
  _applyLimit(cache, ref.read(settingsProvider).streamCacheMb, used);
  ref.listen(settingsProvider.select((s) => s.streamCacheMb), (_, mb) => _applyLimit(cache, mb, used));
  final preparer = StreamPreparer(
    cache: ref.watch(streamCacheProvider),
    streamRows: ref.watch(streamRowRepositoryProvider),
    youtube: ref.watch(youtubeServiceProvider),
    offlineFile: ref.watch(offlineStoreLookupProvider)?.fileFor,
    isMetered: () async => (await ref.read(networkProbeProvider).current()).metered,
    prefetchOnMetered: () => ref.read(settingsProvider).mobilePrefetch,
    quality: () => ref.read(settingsProvider).streamQuality,
    isOnline: () async => (await ref.read(networkProbeProvider).current()).online,
  );
  ref.onDispose(preparer.dispose);
  return preparer;
});

/// What the trigger runs for a row; a provider so a test can watch the calls.
/// One run per row at a time: the trigger and Shuffle+'s block share it (D-353).
final streamEnrichRowProvider = Provider<Future<void> Function(int rowId)>((ref) {
  final running = <int, Future<void>>{};
  return (id) => running[id] ??=
      // The one engine (D-683): status, «nothing» marks, empty fields only, the auto switches.
      // No switch on: nothing to ask (completeOne would still run the recognition).
      Future.sync(() async {
            final parts = autoParts(ref.read(settingsProvider));
            if (parts.isNotEmpty) await ref.read(enrichEngineProvider).completeOne(id, parts);
          })
          .whenComplete(() {
            running.remove(id); // a block body: returning the Future would make it wait for itself
          });
});

/// Tells the trigger which row plays; kept alive by the app widget.
final streamEnrichTriggerProvider = Provider<StreamEnrichTrigger>((ref) {
  final trigger = StreamEnrichTrigger(ref.read(streamEnrichRowProvider));
  void update() {
    final t = ref.read(currentTrackProvider).value;
    final row = t == null
        ? null
        : t.queueId.isOnline
            // Not currentShadowRowProvider: read inside a listener it can still hold the previous track's row.
            ? ref.read(onlineEntriesProvider)?.entryOf(QueueId(t.id))?.trackId
            : t.kind == kStreamKind
                ? t.id
                : null;
    trigger.update(t?.id, row);
  }

  ref.listen(currentTrackProvider, (_, _) => update());
  ref.listen(currentShadowRowProvider, (_, _) => update()); // fires when the row is bound
  return trigger;
});

/// «Scarica» on a cached track moves the file instead of downloading it (46.3).
final streamPromoterProvider = Provider<StreamPromoter>((ref) => StreamPromoter(
      cache: ref.watch(streamCacheProvider),
      tracks: ref.watch(trackRepositoryProvider),
      streamRows: ref.watch(streamRowRepositoryProvider),
      coverRows: ref.watch(coverRowsRepositoryProvider),
      covers: ref.watch(coverStoreProvider),
      offlineFile: ref.watch(offlineStoreLookupProvider)?.fileFor,
      offlineRemove: ref.watch(offlineStoreLookupProvider)?.remove,
      downloadFolder: () => resolveDownloadFolder(ref.read(folderRepositoryProvider), location: ref.read(settingsProvider).downloadLocation),
      index: () => ref.read(downloadIndexProvider.future),
      scan: (folder, path) async {
        await for (final _ in ref.read(libraryScannerProvider).scanFiles(folder, [path])) {}
      },
      tag: ref.read(downloadTaggerProvider).tag,
      publish: isAndroid ? ref.read(mediaPublisherProvider).publish : null,
      workDir: isAndroid
          ? () async => await publishesToMediaStore()
              ? downloadWorkDir()
              : (await resolveDownloadFolder(ref.read(folderRepositoryProvider), location: ref.read(settingsProvider).downloadLocation))!.$1
          : null,
      onShadowMerged: (gone, keep) => ref.read(audioHandlerProvider).replaceQueueId(QueueId(gone), QueueId(keep)),
    ));

/// Whether the device has a network now (always true off Android). AutoDispose: a missed
/// `changed` event must not pin a stale value; reopening the queue re-reads the probe.
final networkOnlineProvider = StreamProvider.autoDispose<bool>((ref) async* {
  final probe = ref.watch(networkProbeProvider);
  yield (await probe.current()).online;
  await for (final _ in probe.changes) {
    yield (await probe.current()).online;
  }
});

/// With no network: ids of the queue's streamed tracks that are not in the cache
/// (the player skips them, D-577). Null while online.
final queueOfflineOutProvider = FutureProvider.autoDispose<Set<int>?>((ref) async {
  if (await ref.watch(networkOnlineProvider.future)) return null;
  final queue = await ref.watch(queueProvider.future);
  final online = ref.watch(onlineEntriesProvider);
  final cache = ref.watch(streamCacheProvider);
  final offline = ref.watch(offlineStoreLookupProvider);
  final handler = ref.read(audioHandlerProvider);
  Future<bool> hasFile(String key) async => await offline?.fileFor(key) != null || await cache.fileFor(key) != null;
  final playable = await playableAmong(
    [for (final t in queue) t.id],
    online: online,
    rowsOf: (ids) async {
      final want = ids.toSet();
      return [for (final t in queue) if (want.contains(t.id)) t];
    },
    downloadedIds: (rs) async => [for (final r in rs) await _downloaded(handler, r)],
    hasFile: (key, _) => hasFile(key),
  );
  // Only a streamed entry with a cache key can be «out»: a radio, a library track or a row with no key has none to miss.
  final out = <int>{};
  for (final t in queue) {
    if (playable.contains(t.id)) continue;
    final String? key;
    if (t.queueId.isOnline) {
      key = online?.entryOf(QueueId(t.id))?.result.indexKey;
      if (key != null && online?.trackOf(QueueId(t.id)) == null && await hasFile(key)) continue; // playableAmong skips a track-less entry
    } else {
      key = t.kind == kStreamKind ? keyOfStreamPath(t.path) : null;
    }
    if (key != null) out.add(t.id);
  }
  return out;
});

Future<int?> _downloaded(CodecoreAudioHandler handler, YtResult r) async {
  try {
    return await handler.libraryIdOf?.call(r);
  } on Object catch (e, st) {
    AppLog.w('download lookup failed: offline queue', e, st);
    return null;
  }
}
