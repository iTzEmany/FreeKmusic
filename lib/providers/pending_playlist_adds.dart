import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../services/online/ytdlp/download_queue.dart';
import 'add_to_playlist_tag.dart';
import '../core/online/yt_types.dart';
import 'database_providers.dart';
import 'player_streams.dart' show audioHandlerProvider, onlineEntriesProvider;
import 'youtube_providers.dart';
import '../core/audio/queue_id.dart';

export 'add_to_playlist_tag.dart';

/// Puts a downloaded suggestion into the playlist it was asked for.
class PendingPlaylistAdds {
  PendingPlaylistAdds({
    required Stream<DownloadItem> settled,
    required this.trackIdForPath,
    required this.addTracks,
    this.replaceStream,
  }) {
    _sub = settled.listen((i) => unawaited(_onSettled(i)));
  }

  final Future<int?> Function(String path) trackIdForPath;
  final Future<void> Function(int playlistId, List<int> trackIds) addTracks;

  /// Called for every finished download with its result and the new library
  /// track id: swaps the stream entries of that song in the queue.
  final void Function(YtResult result, int trackId)? replaceStream;
  late final StreamSubscription<DownloadItem> _sub;

  Future<void> _onSettled(DownloadItem item) async {
    final playlists = parseAddToPlaylistTag(item.tag);
    final path = item.path;
    if (item.status != DownloadStatus.done || path == null) return;
    if (playlists.isEmpty && replaceStream == null) return;
    try {
      final id = await trackIdForPath(path);
      if (id == null) return;
      // The queue must play the file now, not the stream address (it expires).
      replaceStream?.call(item.result, id);
      for (final p in playlists) {
        try {
          await addTracks(p, [id]);
        } on Object catch (e, st) {
          AppLog.w('add to playlist $p after download failed', e, st);
        }
      }
    } on Object catch (e, st) {
      AppLog.w('add to playlist after download failed', e, st);
    }
  }

  void dispose() => unawaited(_sub.cancel());
}

/// Started by the shell, which reads it.
final pendingPlaylistAddsProvider = Provider<PendingPlaylistAdds>((ref) {
  final adds = PendingPlaylistAdds(
    settled: ref.watch(downloadsProvider.notifier).settled,
    trackIdForPath: ref.watch(trackRepositoryProvider).idForPath,
    addTracks: (playlist, ids) =>
        ref.read(playlistRepositoryProvider).addTracks(playlist, ids),
    replaceStream: (result, trackId) {
      final online = ref.read(onlineEntriesProvider);
      final handler = ref.read(audioHandlerProvider);
      for (final old in online?.idsOf(result) ?? const <QueueId>[]) {
        handler.replaceQueueId(old, QueueId(trackId));
      }
    },
  );
  ref.onDispose(adds.dispose);
  return adds;
});
