import 'dart:math' as math;

import '../../core/app_log.dart';
import '../../core/online/yt_types.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/stream_key.dart';
import '../../data/repositories/track_kinds.dart';
import '../../data/repositories/track_repository.dart';
import '../karaoke_video/karaoke_video.dart' show isKaraokeVideo;
import '../karaoke_video/karaoke_video_gate.dart';
import '../stream/stream_preparer.dart';
import 'karaoke_link.dart';
import 'online_entries.dart';
import 'play_queue.dart';

/// Finds what can play: the file of a queue entry (the library's, or a streamed
/// one in the cache) and, with no network, the nearest entry that has one. Knows
/// nothing of the handler: it gets what it needs through the constructor.
class PlayableFinder {
  PlayableFinder({
    required this.queue,
    required this.tracks,
    required this.current,
    required this.online,
    required this.preparer,
    required this.libraryIdOf,
    required this.libraryIdsOf,
    required this.karaoke,
    required this.karaokeSource,
    required this.videoGate,
    required this.loadToken,
    required this.isQuiet,
    required this.playWhenReady,
    required this.stayStill,
    required this.goIdle,
    required this.loadCurrent,
    required this.queueChanged,
    required this.onFailure,
  });

  final PlayQueue queue;
  final TrackRepository tracks;
  final Track? Function() current;
  final OnlineEntries? Function() online;
  final StreamPreparer? Function() preparer;

  /// The library row an online result was downloaded to, if any; and the same for many at once.
  final Future<int?> Function(YtResult)? Function() libraryIdOf;
  final Future<List<int?>> Function(List<YtResult>)? Function() libraryIdsOf;
  bool _lookupWarned = false;

  /// [libraryIdOf] that never throws: an unreadable index means «not downloaded».
  Future<int?> downloadedId(YtResult r) async {
    try {
      final id = await libraryIdOf()?.call(r);
      _lookupWarned = false;
      return id;
    } on Object catch (e, st) {
      _lookupFailed(e, st);
      return null;
    }
  }

  /// [downloadedId] for many results (one DB read when the batch lookup is set).
  Future<List<int?>> downloadedIds(List<YtResult> rs) async {
    final batch = libraryIdsOf();
    if (batch == null) return [for (final r in rs) await downloadedId(r)];
    try {
      final ids = await batch(rs);
      _lookupWarned = false;
      return ids;
    } on Object catch (e, st) {
      _lookupFailed(e, st);
      return List.filled(rs.length, null);
    }
  }

  void _lookupFailed(Object e, StackTrace st) {
    if (!_lookupWarned) AppLog.w('download lookup failed: online entries stream', e, st);
    _lookupWarned = true; // one line per failure streak, not per entry
  }

  final KaraokeLink karaoke;
  final Future<String?> Function(Track track, String? streamKey)? Function() karaokeSource;
  final KaraokeVideoGate? Function() videoGate;

  final int Function() loadToken;

  /// A cold restore that fails is only logged, unless a ▶ came meanwhile.
  final bool Function(int token) isQuiet;
  final bool Function() playWhenReady;
  final void Function(String why) stayStill;
  final Future<void> Function() goIdle;
  final Future<void> Function({required bool play}) loadCurrent;
  final void Function() queueChanged;

  /// The one network failure told to the user.
  final void Function(String? title) onFailure;

  static bool isRemoteEpisode(Track t) =>
      t.kind == kEpisodeKind && isRemoteEpisodePath(t.path);

  /// With no network (the probe's state: no network I/O here), a stream not in the
  /// cache is passed over to the nearest queue entry that can play (D-577); true
  /// when it was. With none left the player stops with one network failure.
  Future<bool> skipOffline(StreamPreparer p, String key, YtResult res, {required bool play, required int token, required bool back}) async {
    if (await p.cachedFile(key, res) != null || await p.isOnline()) return false;
    if (token != loadToken()) return true;
    if (isQuiet(token)) {
      stayStill('restored stream not cached and offline');
      return true;
    }
    if (await jumpToAvailable(back: back, play: playWhenReady(), token: token)) return true;
    if (token != loadToken()) return true;
    onFailure(current()?.title);
    await goIdle();
    return true;
  }

  /// How many queue entries one batched check looks at; the walk stops at the first chunk with a hit.
  static const walkChunk = 200;

  /// Queue index of the nearest entry in the direction of [back] that has a file
  /// (the library's or a cached stream), wrapping when repeating; null if none.
  Future<int?> availableIndex({required bool back}) async {
    // The scan awaits: a queue that changed meanwhile makes the index stale, so scan again.
    for (var attempt = 0; attempt < 3; attempt++) {
      final revision = queue.revision;
      final found = await _scan(back: back);
      if (revision == queue.revision) return found;
    }
    return null;
  }

  Future<int?> _scan({required bool back}) async {
    final items = List.of(queue.items); // the walk awaits: a view would follow the queue
    final at = queue.currentIndex;
    final n = items.length;
    final wrap = queue.repeat != PlayRepeat.off;
    final walk = <int>[];
    for (var k = 1; k < n; k++) {
      final j = back ? at - k : at + k;
      if ((j < 0 || j >= n) && !wrap) break;
      walk.add((j % n + n) % n);
    }
    for (var from = 0; from < walk.length; from += walkChunk) {
      final chunk = walk.sublist(from, math.min(from + walkChunk, walk.length));
      final ok = await playableAmong(
        [for (final i in chunk) items[i]],
        online: online(),
        rowsOf: tracks.getByIds,
        downloadedIds: downloadedIds,
        hasFile: (key, _) async => await preparer()?.hasFile(key) ?? false,
      );
      for (final i in chunk) {
        if (ok.contains(items[i])) return i;
      }
    }
    return null;
  }

  /// Moves to [availableIndex] and loads it; false (nothing changed) when there is none.
  Future<bool> jumpToAvailable({required bool back, required bool play, required int token}) async {
    final i = await availableIndex(back: back);
    if (token != loadToken()) return true;
    if (i == null) return false;
    queue.jumpTo(i);
    queueChanged();
    await loadCurrent(play: play);
    return true;
  }

  /// A skip with no network: the index to go to, or null after telling the user once
  /// that nothing ahead can play (the current track keeps playing).
  Future<int?> offlineSkipTarget({required bool back}) async {
    final p = preparer();
    if (p == null || await p.isOnline()) return null;
    final i = await availableIndex(back: back);
    if (i == null) {
      onFailure(current()?.title);
      return -1;
    }
    return i;
  }

  /// What the window may prepare for queue id [id]: a track with a file (the
  /// library's, or a streamed one in the cache), else null: a plain load (R-80).
  Future<({Track track, String path})?> nextFile(int id) async {
    final found = await plainNextFile(id);
    // A karaoke video waits for its first frame: it goes through loadCurrent, not the gapless window.
    if (found != null && videoGate() != null && isKaraokeVideo(found.track)) {
      karaoke.clearNext();
      return null;
    }
    final hook = karaokeSource();
    if (found == null || hook == null) {
      karaoke.clearNext();
      return found;
    }
    final entry = online()?.entryOf(QueueId(id));
    final key = isStreamTrack(found.track) || isRemoteEpisode(found.track)
        ? entry?.result.indexKey ?? keyOfStreamPath(found.track.path)
        : null;
    final base = await hook(found.track, key);
    karaoke.set(next: base == null ? null : (id: found.track.id, path: base));
    if (base == null) return found;
    return (track: found.track, path: base);
  }

  Future<({Track track, String path})?> plainNextFile(int id) async {
    final cur = current();
    if (cur != null &&
        cur.id == id &&
        !isStreamTrack(cur) &&
        !isRemoteEpisode(cur)) {
      return (track: cur, path: cur.path); // repeat one
    }
    final entry = online()?.entryOf(QueueId(id));
    if (QueueId(id).isOnline && entry == null) return null; // radio or forgotten
    final libId = entry == null ? null : await downloadedId(entry.result);
    final lib = libId == null ? null : await tracks.getById(libId);
    if (lib != null) return (track: lib, path: lib.path);
    final track = entry == null
        ? await tracks.getById(id)
        : online()?.trackOf(QueueId(id));
    if (track == null) return null;
    if (!isStreamTrack(track) && !isRemoteEpisode(track)) {
      return (track: track, path: track.path);
    }
    final key = entry?.result.indexKey ?? keyOfStreamPath(track.path);
    final res =
        entry?.result ?? (key == null ? null : streamResultOfRow(key, track));
    final file = key == null || res == null
        ? null
        : await preparer()?.cachedFile(key, res);
    return file == null ? null : (track: track, path: file.path);
  }
}

/// Which of the queue ids [ids] have a file to play with no network: a library
/// track, a download, or a streamed one in the cache or the Offline store. One
/// batched read per kind instead of one per entry (F-101); the queue sheet uses
/// it too. Radio and forgotten online entries have no file.
Future<Set<int>> playableAmong(
  List<int> ids, {
  required OnlineEntries? online,
  required Future<List<Track>> Function(List<int> ids) rowsOf,
  required Future<List<int?>> Function(List<YtResult> rs) downloadedIds,
  required Future<bool> Function(String key, YtResult res) hasFile,
}) async {
  final ok = <int>{};
  final onlineIds = <int>[];
  final plainIds = <int>[];
  for (final id in ids) {
    if (!QueueId(id).isOnline) {
      plainIds.add(id);
    } else if (online?.entryOf(QueueId(id)) != null) {
      onlineIds.add(id);
    }
  }
  final downloaded = await downloadedIds([for (final id in onlineIds) online!.entryOf(QueueId(id))!.result]);
  for (var i = 0; i < onlineIds.length; i++) {
    final id = onlineIds[i];
    if (downloaded[i] != null) {
      ok.add(id);
      continue;
    }
    final track = online!.trackOf(QueueId(id));
    final res = online.entryOf(QueueId(id))!.result;
    if (track == null) continue;
    if ((!isStreamTrack(track) && !PlayableFinder.isRemoteEpisode(track)) || await hasFile(res.indexKey, res)) {
      ok.add(id);
    }
  }
  for (final track in await rowsOf(plainIds)) {
    if (!isStreamTrack(track) && !PlayableFinder.isRemoteEpisode(track)) {
      ok.add(track.id);
      continue;
    }
    final key = keyOfStreamPath(track.path);
    if (key != null && await hasFile(key, streamResultOfRow(key, track))) ok.add(track.id);
  }
  return ok;
}

/// The library ids of the downloads of [rs]: one path lookup per result (a failing one logs and
/// counts as «not downloaded», the others still count) and one DB read for all the paths.
Future<List<int?>> libraryIdsOfBatch(
  List<YtResult> rs, {
  required Future<String?> Function(YtResult r) pathOf,
  required Future<Map<String, int>> Function(List<String> paths) idsForPaths,
}) async {
  final paths = <String?>[];
  for (final r in rs) {
    try {
      paths.add(await pathOf(r));
    } on Object catch (e, st) {
      AppLog.w('download lookup failed: ${r.id}', e, st);
      paths.add(null);
    }
  }
  final ids = await idsForPaths([for (final p in paths) ?p]);
  return [for (final p in paths) p == null ? null : ids[p]];
}
