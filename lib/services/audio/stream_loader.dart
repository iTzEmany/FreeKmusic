import 'dart:async';
import 'dart:io';

import '../../core/app_log.dart';
import '../../core/online/yt_types.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/stream_key.dart';
import '../../data/repositories/track_kinds.dart';
import '../online/ytdlp/vanished_tracks.dart' show isVideoGone;
import '../stream/stream_preparer.dart';
import 'audio_backend.dart';
import 'load_state.dart';
import 'online_entries.dart';
import 'play_queue.dart';
import 'playable_finder.dart';
import 'playback_failure.dart';
import '../../data/repositories/stream_row_repository.dart';

/// The streamed track of a load: gets its address or file from the [StreamPreparer],
/// binds its shadow row, recovers when the address expires (R-76) and tells the preparer
/// what is queued. Knows nothing of the handler: it gets what it needs through the constructor.
class StreamLoader {
  StreamLoader({
    required this.backend,
    required this.queue,
    required this.streamRows,
    required this.finder,
    required this.ls,
    required this.online,
    required this.preparer,
    required this.onLoadFailure,
    required this.windowChanged,
    required this.state,
    required this.speed,
    required this.position,
    required this.current,
    required this.setTiming,
  });

  final AudioBackend backend;
  final PlayQueue queue;
  final StreamRowRepository streamRows;
  final PlayableFinder finder;
  final LoadState ls;
  final OnlineEntries? Function() online;
  final StreamPreparer? Function() preparer;
  final Future<void> Function(
    PlaybackFailureReason reason,
    Track? track,
    int token, {
    bool play,
  })
  onLoadFailure;

  /// The backend's window of the next track is stale: made again.
  final void Function() windowChanged;
  final BackendState Function() state;
  final double Function() speed;
  final Duration Function() position;
  final Track? Function() current;
  final void Function(LoadTiming? timing) setTiming;

  static const _lanConnectTimeout = Duration(seconds: 5);
  int _syncToken = 0;

  /// Looks again for the shadow row of the streamed track now playing (the
  /// player's «Riprova»): asks the preparer for the file again (a failed job
  /// is replaced), then binds the row.
  Future<void> retryShadow() async {
    final token = ls.token;
    final id = queue.currentId;
    final entry = id == null ? null : online()?.entryOf(QueueId(id));
    final p = preparer();
    if (entry == null || entry.trackId != null || p == null) return;
    final key = entry.result.indexKey;
    try {
      await syncPreparer();
      await p.ready(key, entry.result);
    } on Object catch (e, st) {
      AppLog.w('shadow row of $key: retry failed', e, st);
      return;
    }
    await bindShadow(key, entry.id, token);
  }


  /// The address of the streamed track failed while playing (expired, network
  /// change): asks the preparer again and goes on from the same position (R-76).
  Future<void> recoverFromUrl() async {
    final s = ls.url, p = preparer();
    final token = ls.token;
    if (s == null || s.recovering || p == null) return;
    final key = s.key, r = s.res;
    s.recovering = true;
    ls.recoverOnPlay = false;
    final pos = position();
    ls.waitingStream = true;
    try {
      final StreamStart began;
      if (++s.recoveries > 2) {
        began = StreamStart.file(
          await asStream<File>(key, p.ready(key, r)),
        ); // no more addresses
      } else {
        began = await asStream(key, p.restart(key, r));
      }
      final fromUrl = await loadStart(p, began, key, r, s.entry, token);
      if (fromUrl == null) return;
      if (!fromUrl && ls.url == s) ls.url = null;
      if (speed() != 1.0) await backend.setSpeed(speed());
      if (token != ls.token) return;
      if (pos > Duration.zero) await backend.seek(pos);
      if (token != ls.token) return;
      ls.waitingStream = false;
      ls.playPending = ls.playWhenReady;
      if (ls.playWhenReady) {
        await backend.play();
      } else {
        await backend.pause();
      }
      windowChanged(); // the new load dropped the backend's window
    } on Object catch (e, st) {
      AppLog.w('stream $key could not be restarted', e, st);
      if (token == ls.token) {
        ls.waitingStream = false;
        await onLoadFailure(
          e is StreamNotReady && e.offline
              ? PlaybackFailureReason.networkUnavailable
              : current()?.kind == kEpisodeKind
              ? PlaybackFailureReason.episodeUnavailable
              : PlaybackFailureReason.onlineUnavailable,
          current(),
          token,
          play: ls.playWhenReady,
        );
      }
    } finally {
      s.recovering = false;
      if (token == ls.token) ls.waitingStream = false;
    }
  }

  /// Runs [f]; a failure is logged and comes out as a [StreamNotReady].
  Future<T> asStream<T>(String key, Future<T> f) async {
    try {
      return await f;
    } on Object catch (e, st) {
      AppLog.w('stream $key is not ready', e, st);
      throw StreamNotReady(e);
    }
  }

  /// Gets [began] loaded: its address (opened, the file follows in the
  /// background) or else the file (waited for). Returns where it plays from
  /// (true: the address, false: the file), or null when a newer load took over.
  Future<bool?> loadStart(
    StreamPreparer p,
    StreamStart began,
    String key,
    YtResult res,
    QueueId? entryId,
    int token,
  ) async {
    if (token != ls.token) return null;
    var file = began.file;
    if (file == null) {
      ls.waitingStream = false;
      ls.playPending = ls.playWhenReady; // 247.10: no gap before `playing`
      try {
        await backend.loadUri(began.url!, headers: began.headers, clip: ls.clip);
        if (token != ls.token) return null;
        // Plays count on the shadow row, which exists once the file does (the same job).
        unawaited(
          p
              .ready(key, res)
              .then(
                (_) => bindShadow(key, entryId, token),
                onError: (Object e, StackTrace st) =>
                    AppLog.w('stream $key: no file after the address', e, st),
              ),
        );
        return true;
      } on BackendException catch (e) {
        if (token != ls.token) return null;
        // No message to the user: the file comes, a little later (R-75).
        AppLog.i(
          'stream timing key=$key fallback=${e.expired ? 'expired' : 'load-failed'}',
        );
        ls.waitingStream = true;
      }
    }
    final File ready = file ?? await asStream<File>(key, p.ready(key, res));
    if (token != ls.token) return null;
    await bindShadow(key, entryId, token);
    if (token != ls.token) return null;
    ls.waitingStream = false;
    ls.playPending = ls.playWhenReady;
    await backend.load(ready.path, clip: ls.clip);
    return token == ls.token ? false : null;
  }

  Future<void> bindShadow(String key, QueueId? entryId, int token) async {
    if (entryId == null) return;
    try {
      final row = await streamRows.streamRow(key);
      if (token != ls.token || row == null) return;
      ls.shadowId = row.id;
      online()?.bindRow(entryId, row.id);
    } on Object catch (e, st) {
      AppLog.w('shadow row of $key unreadable: plays are not counted', e, st);
    }
  }

  /// The address failed: recover now if the user wants to hear it, else at ▶.
  void onUrlError() {
    if (ls.playWhenReady) {
      unawaited(recoverFromUrl());
    } else {
      ls.recoverOnPlay = true;
    }
  }

  /// Tells the preparer the upcoming streamed tracks, current first. Only the
  /// next [_lookupAhead] library ids are read from the DB to find kind-2 rows,
  /// and only the next [_lookupAhead] online entries are checked for a download.
  static const _lookupAhead = 30;
  Future<void> syncPreparer() async {
    final p = preparer();
    if (p == null) return;
    final token = ++_syncToken;
    final from = queue.currentIndex < 0 ? 0 : queue.currentIndex;
    final ids = queue.items.skip(from).toList();
    final List<Track> rows;
    try {
      rows = await streamRows.streamRowsAmong(
        [
          for (final i in ids)
            if (!QueueId(i).isOnline) i,
        ].take(_lookupAhead).toList(),
      );
    } on Object catch (e, st) {
      AppLog.w('could not read the queue for the stream preparer', e, st);
      return;
    }
    if (token != _syncToken) return;
    final byId = {for (final r in rows) r.id: r};
    final out = <StreamItem>[];
    var looked = 0;
    for (var pos = 0; pos < ids.length; pos++) {
      final id = ids[pos];
      if (QueueId(id).isOnline) {
        final r = online()?.entryOf(QueueId(id))?.result;
        if (r != null &&
            (looked++ >= _lookupAhead || await finder.downloadedId(r) == null)) {
          out.add(StreamItem(r.indexKey, r, pos: pos));
        }
        if (token != _syncToken) return;
      } else {
        final row = byId[id];
        final key = row == null
            ? null
            : keyOfStreamPath(row.path); // streamRowsAmong: kind 2 and 1
        if (key != null) out.add(StreamItem(key, streamResultOfRow(key, row!), pos: pos));
      }
    }
    p.setQueue(out);
  }

  /// A LAN entry («Continua qui»): the other device's address plays as it is.
  Future<bool> loadLan(LanSource lan, int token) async {
    // The old track stops now, not when the other device answers.
    if (state() == BackendState.playing) await backend.pause();
    if (token != ls.token) return false;
    // A dead device must not hold the queue for the OS connect timeout on every entry.
    try {
      if (ls.deadLanHosts.contains(lan.uri.authority)) throw const BackendException('lan device is gone');
      await backend.loadUri(lan.uri, headers: lan.headers).timeout(_lanConnectTimeout);
    } on TimeoutException {
      throw const BackendException('lan device did not answer');
    }
    return true;
  }

  /// An episode not downloaded: its feed address plays as it is.
  Future<bool> loadDirect(Track track, int token) async {
    // The fragment only tells apart two episodes with one address: the server never sees it.
    final uri = Uri.tryParse(track.path)?.removeFragment();
    if (uri == null) throw const BackendException('bad episode address');
    // The old track stops now, not when the network answers.
    if (state() == BackendState.playing) await backend.pause();
    if (token != ls.token) return false;
    await backend.loadUri(uri);
    return true;
  }

  /// A streamed track: waits for the preparer, then plays from its address or its file.
  Future<bool> loadStreamed(LoadPlan plan) async {
    final token = plan.token, play = plan.play, streamKey = plan.streamKey!;
    final p = preparer();
    if (p == null) throw const BackendException('no stream preparer');
    // The old track stops now; the new one starts when its file is there.
    ls.waitingStream = true;
    ls.playWhenReady = play;
    if (state() == BackendState.playing) await backend.pause();
    if (token != ls.token) return false;
    // The queue goes to the preparer first, so the current one runs first.
    await plan.synced;
    if (token != ls.token) return false;
    final entry = plan.entry;
    final res = entry?.result ?? streamResultOfRow(streamKey, plan.track);
    if (await finder.skipOffline(p, streamKey, res, play: play, token: token, back: plan.back)) return false;
    final began = await asStream(streamKey, p.start(streamKey, res));
    if (token != ls.token) return false;
    plan.playNow = ls.playWhenReady;
    final fromUrl = await loadStart(p, began, streamKey, res, entry?.id, token);
    if (fromUrl == null) return false;
    plan.playNow = ls.playWhenReady;
    if (fromUrl) ls.url = UrlSession(streamKey, res, entry?.id);
    if (play) setTiming(plan.timingOf(streamKey, fromUrl ? 'url' : 'cache'));
    return true;
  }
}

/// The stream of a track could not be had; [offline] when the network is why.
class StreamNotReady extends BackendException {
  StreamNotReady(Object cause)
    : offline = cause is YtException && cause.kind == YtErrorKind.network,
      ageRestricted = isAgeRestricted(cause),
      gone = isVideoGone(cause),
      super('stream not ready: $cause');
  final bool offline;
  final bool ageRestricted;

  /// The video is gone (not merely age-gated).
  final bool gone;
}
