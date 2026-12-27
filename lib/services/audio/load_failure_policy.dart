import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import 'audio_backend.dart';
import 'episode_bookmarks.dart';
import 'listen_tracker.dart';
import 'load_state.dart';
import '../../data/repositories/track_kinds.dart' show TrackQueueId;
import 'online_entries.dart';
import 'play_queue.dart';
import 'playback_failure.dart';
import 'radio_session.dart';
import 'resume_point.dart';
import '../../core/audio/queue_id.dart';

/// What a failed load, a cut stream and the end of the queue lead to: stay still, tell the user,
/// move on or go idle, with the counters that bound a run of failures. Knows nothing of the
/// handler: it gets what it needs through the constructor.
class LoadFailurePolicy {
  LoadFailurePolicy({
    required this.backend,
    required this.queue,
    required this.ls,
    required this.radio,
    required this.listen,
    required this.bookmarks,
    required this.online,
    required this.current,
    required this.position,
    required this.lengthOf,
    required this.disposed,
    required this.unpark,
    required this.publish,
    required this.clearWindow,
    required this.dropCurrent,
    required this.nextInQueue,
    required this.loadCurrent,
    required this.onError,
    required this.audioPermission,
    required this.onLanFailed,
  });

  /// Failures in a row after which the queue goes idle.
  static const maxConsecutiveErrors = 3;

  final AudioBackend backend;
  final PlayQueue queue;
  final LoadState ls;
  final RadioSession radio;
  final ListenTracker listen;
  final EpisodeBookmarks bookmarks;
  final OnlineEntries? Function() online;
  final Track? Function() current;
  final Duration Function() position;
  final int Function(Track t) lengthOf;
  final bool Function() disposed;
  final void Function() unpark;
  final void Function(AudioProcessingState processing) publish;
  final void Function() clearWindow;

  /// Nothing is current any more: the track, the on-air text, the position and the item go.
  final void Function() dropCurrent;
  final int? Function({bool auto}) nextInQueue;
  final Future<void> Function({required bool play}) loadCurrent;
  final void Function(PlaybackFailure failure) onError;
  final Future<bool> Function()? Function() audioPermission;
  final void Function(QueueId id)? Function() onLanFailed;

  int consecutiveErrors = 0;

  /// LAN failures do not stop the player at [maxConsecutiveErrors] (a gone device fails a whole run),
  /// only when the whole queue failed (repeat-all must not loop forever).
  int lanErrors = 0;
  int _interruptedRetries = 0;
  bool permissionReported = false;

  /// Items that broke after loading. A good load does not clear it (a dead audio output loads
  /// every file): only real listening or a choice of the user does.
  int cuts = 0;

  /// A track played, advanced by itself or was chosen: the run of failures starts over.
  void resetErrors() {
    cuts = 0;
    _resetLoadErrors();
  }

  void _resetLoadErrors() => consecutiveErrors = _interruptedRetries = lanErrors = 0;

  /// A track loaded: the failures start over, and a missing audio permission is told again.
  void onLoaded() {
    _resetLoadErrors();
    permissionReported = false;
  }

  /// A load cut by something that is not a newer request of ours may be asked again, twice at most.
  bool takeInterruptedRetry() {
    if (_interruptedRetries < 2) {
      _interruptedRetries++;
      return true;
    }
    _interruptedRetries = 0;
    return false;
  }

  /// A load that ends with no skip and no message: logged, and the spinner stops.
  void stayStill(String why) {
    AppLog.w(why);
    ls.waitingStream = ls.playPending = false;
    publish(AudioProcessingState.idle);
  }

  /// The one exit of a failed load: stay still (cold restore), stay paused (no audio
  /// permission), or tell the user and move on (or go idle after a run of failures).
  Future<void> onLoadFailure(
    PlaybackFailureReason reason,
    Track? track,
    int token, {
    bool play = true,
  }) async {
    if (disposed()) return;
    if (ls.isQuiet(token)) {
      bookmarks.noSaveId = track?.id;
      stayStill('restored track not loaded: ${track?.title} ($reason)');
      return;
    }
    final ask = audioPermission();
    if (track != null &&
        ask != null &&
        (reason == PlaybackFailureReason.fileMissing || reason == PlaybackFailureReason.unplayable)) {
      var denied = false;
      try {
        denied = !await ask();
      } on Object catch (err, st) {
        AppLog.w('audio permission check failed', err, st);
      }
      if (token != ls.token) return;
      if (denied) {
        // D-678: no permission is not a bad file: stay paused on it, say so once.
        bookmarks.noSaveId = track.id;
        ls.playWhenReady = false;
        if (!permissionReported) {
          permissionReported = true;
          onError(PlaybackFailure(track.title, PlaybackFailureReason.permissionDenied));
        }
        await backend.stop(); // idle, so the next ▶ loads it again
        stayStill('audio permission denied');
        return;
      }
    }
    final lanFail = track != null && online()?.isLanId(QueueId(track.id)) == true;
    if (lanFail) {
      lanErrors++;
    } else {
      consecutiveErrors++;
    }
    // What the failed track reports from here on (position 0, a seek never reached) is not a place
    // somebody listened to: its bookmark stays as it was until it plays again.
    bookmarks.noSaveId = track?.id;
    onError(PlaybackFailure(track?.title, reason, consecutiveErrors));
    // Idle when nothing can play any more; the count is only a bound so a repeat loop cannot spin forever.
    final allDead = queue.items.every((i) {
      final l = online()?.lanOf(QueueId(i));
      return l != null && ls.deadLanHosts.contains(l.uri.authority);
    });
    if (consecutiveErrors >= maxConsecutiveErrors || cuts >= maxConsecutiveErrors || allDead || lanErrors > queue.items.length * 2) {
      await goIdle();
      return;
    }
    final next = nextInQueue(auto: true);
    if (next == null) {
      await goIdle();
      return;
    }
    await loadCurrent(play: play);
  }

  Future<void> goIdle() async {
    if (disposed()) return;
    ls.waitingStream = ls.playPending = false;
    unpark();
    ls.url = null;
    radio.reset();
    listen.end();
    bookmarks.save();
    clearWindow();
    ls.token++;
    await backend.stop();
    dropCurrent();
    publish(AudioProcessingState.idle);
  }

  /// A streamed episode stopped well before its end (the network went): it is not heard.
  bool cutShort(Track t) {
    final length = lengthOf(t);
    return length > 0 && !episodeHeard(position(), length);
  }

  /// The place stays, the user is told, and the queue goes on (or stops): never stuck.
  Future<void> failCut(Track t) async {
    AppLog.w('episode "${t.title}" stopped early at ${position()}');
    cuts++;
    bookmarks.save();
    await onLoadFailure(
      PlaybackFailureReason.episodeUnavailable,
      t,
      ls.token,
      play: ls.playWhenReady,
    );
  }

  /// The other device went away while a LAN entry played: skip like an unreachable track.
  Future<void> onLanCut() async {
    final cur = current();
    if (cur == null || ls.handlingCompleted) return;
    ls.handlingCompleted = true;
    try {
      final lan = online()?.lanOf(QueueId(cur.id));
      if (lan != null) ls.deadLanHosts.add(lan.uri.authority);
      onLanFailed()?.call(cur.queueId);
      cuts++;
      await onLoadFailure(PlaybackFailureReason.onlineUnavailable, cur, ls.token, play: ls.playWhenReady);
    } finally {
      ls.handlingCompleted = false;
    }
  }

  /// The player failed on a streamed episode that was already playing.
  Future<void> onStreamCut() async {
    final cur = current();
    if (cur == null || ls.handlingCompleted) return;
    ls.handlingCompleted = true;
    try {
      await failCut(cur);
    } finally {
      ls.handlingCompleted = false;
    }
  }
}
