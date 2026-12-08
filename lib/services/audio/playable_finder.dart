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
    required this.downloadedId,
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

  /// The library row an online result was downloaded to, if any.
  final Future<int?> Function(YtResult r) downloadedId;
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

  /// Queue index of the nearest entry in the direction of [back] that has a file
  /// (the library's or a cached stream), wrapping when repeating; null if none.
  Future<int?> availableIndex({required bool back}) async {
    final items = queue.items;
    final at = queue.currentIndex;
    final n = items.length;
    final wrap = queue.repeat != PlayRepeat.off;
    for (var k = 1; k < n; k++) {
      final j = back ? at - k : at + k;
      if ((j < 0 || j >= n) && !wrap) break;
      final i = (j % n + n) % n;
      if (await plainNextFile(items[i]) != null) return i;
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
    final entry = online()?.entryOf(id);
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
    final entry = online()?.entryOf(id);
    if (isOnlineId(id) && entry == null) return null; // radio or forgotten
    final libId = entry == null ? null : await downloadedId(entry.result);
    final lib = libId == null ? null : await tracks.getById(libId);
    if (lib != null) return (track: lib, path: lib.path);
    final track = entry == null
        ? await tracks.getById(id)
        : online()?.trackOf(id);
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
