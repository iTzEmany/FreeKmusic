import 'dart:io';

import 'package:dio/dio.dart';

import '../core/app_log.dart';
import '../data/db/app_database.dart';
import '../data/repositories/track_repository.dart';
import '../data/sync/track_meta.dart';
import '../services/audio/codecore_audio_handler.dart';
import '../services/jam/jam_models.dart';
import '../services/net/http_factory.dart';
import '../services/online/ytdlp/download_index.dart';
import '../services/stream/stream_cache.dart';

/// The queue as it plays out: from the current track to the end, then the
/// ones that came before it. Nothing is dropped.
List<int> rotateQueueFromCurrent(List<int> ids, int currentIndex) {
  if (currentIndex <= 0 || currentIndex >= ids.length) return [...ids];
  return [...ids.sublist(currentIndex), ...ids.sublist(0, currentIndex)];
}

/// The host's local queue, as tracks, to be the Jam's starting queue.
Future<List<Track>> jamSeedTracks(
  CodecoreAudioHandler handler,
  TrackRepository repo,
) async {
  final ids = rotateQueueFromCurrent([for (final q in handler.queueIds) q.value], handler.currentIndex);
  return [
    for (final t in await repo.getByIds(ids))
      if (!t.missing) t,
  ];
}

const _ytPrefix = 'yt:';

/// The owner's [TrackMeta] of [item] from [uri]; on no answer, 404 or garbage, the
/// basic data the item carries (R-24). Never throws.
Future<TrackMeta> jamFetchMeta(JamItem item, Uri? uri, Map<String, String> headers, {Dio? dio}) async {
  final basic = TrackMeta(title: item.title, artist: item.artist, album: item.album);
  if (uri == null) return basic;
  try {
    final r = await (dio ?? newDio(connect: const Duration(seconds: 5), receive: null)).getUri<Object>(uri,
        options: Options(
            headers: headers,
            responseType: ResponseType.json,
            sendTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 8)));
    return TrackMeta.tryParse(r.data) ?? basic;
  } on DioException catch (e) {
    AppLog.w('jam: no meta for ${item.title}', e);
    return basic;
  }
}

/// The cache key of an online item's `ref` (`yt:<key>`), else null.
String? jamCacheKey(JamItem i) {
  final r = i.ref;
  return r != null && r.startsWith(_ytPrefix) && r.length > _ytPrefix.length
      ? r.substring(_ytPrefix.length)
      : null;
}

/// The owner-side file of [item]: `yt:<key>` is a cache file, a number a library track
/// (K-07); anything else has none. A `yt:` file that left the cache (downloaded into
/// the library meanwhile) is found through [index].
Future<String?> jamLocalFile(JamItem item, StreamCache cache, TrackRepository tracks,
    {DownloadIndex? index, Future<File?> Function(String key)? offlineFile}) async {
  final key = jamCacheKey(item);
  if (key != null) return (await offlineFile?.call(key))?.path ?? (await cache.fileFor(key))?.path ?? await index?.existingPathForKey(key);
  final id = int.tryParse(item.ref ?? '');
  return id == null ? null : (await tracks.getById(id))?.path;
}

/// Cache keys of [ownId]'s online items still to play (current and upcoming).
Set<String> jamPinKeys(JamState? s, String ownId) => {
      for (final (n, i) in (s?.items ?? const <JamItem>[]).indexed)
        if (n >= s!.currentIndex && i.ownerDeviceId == ownId) ?jamCacheKey(i),
    };
