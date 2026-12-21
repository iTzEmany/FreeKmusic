import 'player_streams.dart' show audioHandlerProvider;
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import '../services/online/catalog/collection_matcher.dart';
import '../services/online/catalog/external_collection.dart';
import '../services/online/ytdlp/vanished_tracks.dart';
import '../core/online/yt_types.dart';
import '../data/repositories/stream_key.dart' show keyOfStreamPath;
import 'database_providers.dart';
import 'settings_providers.dart' show settingsProvider;
import 'smart_search_providers.dart' show linkMatchLimiterProvider, sourceCooldownProvider;
import 'youtube_providers.dart' show downloadIndexProvider, youtubeServiceProvider;
import '../core/audio/queue_id.dart';

/// Replaces the saved streams that YouTube dropped (R-242); `main` calls `handle` when the player reports one.
final vanishedTracksProvider = Provider<VanishedTracks>((ref) {
  final tracks = ref.watch(trackRepositoryProvider);
  final log = ref.watch(activityLogRepositoryProvider);
  return VanishedTracks(
    tracks: tracks,
    streamRows: ref.watch(streamRowRepositoryProvider),
    onShadowMerged: (gone, keep) => ref.read(audioHandlerProvider).replaceQueueId(QueueId(gone), QueueId(keep)),
    hasFile: (key) async => await (await ref.read(downloadIndexProvider.future)).existingPathForKey(key) != null,
    search: (row) async {
      // One matcher per search: the library is not consulted, every YouTube Music call is budgeted.
      final matcher = CollectionMatcher(
        youtube: ref.read(youtubeServiceProvider),
        cooldown: ref.read(sourceCooldownProvider),
        limiter: ref.read(linkMatchLimiterProvider),
        library: () => null,
        trackById: tracks.getById,
        thresholds: () {
          return ref.read(settingsProvider).importThresholds;
        },
      );
      final one = ExternalTrack(title: row.title, artists: row.artists, key: '0', durationMs: row.durationMs);
      final (_, m) = await matcher.match([one]).first;
      if (m is TrackReadyOnline) return m.result;
      if (m is TrackNotFound && (m.kind == YtErrorKind.network || m.kind == YtErrorKind.toolMissing)) throw const YtException(YtErrorKind.network);
      return null;
    },
    log: (row, to) => log.add(
      at: nowMs(),
      kind: 'vanished',
      name: row.title,
      failed: to == null,
      detail: jsonEncode({'trackId': row.id, 'from': keyOfStreamPath(row.path), 'to': to?.indexKey}),
    ),
  );
});
