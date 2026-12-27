import 'package:audio_service/audio_service.dart' show AudioServiceRepeatMode, AudioServiceShuffleMode;

import '../../core/app_log.dart';
import '../../core/audio/queue_id.dart';
import '../karaoke_video/karaoke_video_gate.dart';
import 'audio_backend.dart';
import 'load_failure_policy.dart';
import 'load_state.dart';
import 'online_entries.dart';
import 'play_queue.dart';
import 'playable_finder.dart';
import 'player_state.dart';
import 'queue_editor.dart';
import 'radio_session.dart';
import 'remote_transport.dart';
import 'stream_loader.dart';
import 'track_loader.dart';
import 'window_control.dart';

/// What the transport buttons do (play, pause, stop, seek, skip): with a Jam they go to the Jam,
/// else to the local player. Knows nothing of the handler: it gets what it needs through the constructor.
class PlayControls {
  PlayControls({
    required this.backend,
    required this.queue,
    required this.ps,
    required this.ls,
    required this.edit,
    required this.finder,
    required this.loader,
    required this.streams,
    required this.radio,
    required this.failures,
    required this.win,
    required this.remote,
    required this.radioNow,
    required this.queueRadio,
    required this.videoGate,
    required this.queueChanged,
    required this.republish,
    required this.showPaused,
  });

  final AudioBackend backend;
  final PlayQueue queue;
  final PlayerState ps;
  final LoadState ls;
  final QueueEditor edit;
  final PlayableFinder finder;
  final TrackLoader loader;
  final StreamLoader streams;
  final RadioSession radio;
  final LoadFailurePolicy failures;
  final WindowControl win;
  final RemoteTransport? Function() remote;
  final RadioEntry? Function() radioNow;
  final RadioEntry? Function() queueRadio;
  final KaraokeVideoGate? Function() videoGate;
  final void Function() queueChanged;

  /// Publishes the session again with the processing state it has.
  final void Function() republish;

  /// Shows «paused» now (the user paused while a seek waited for the karaoke video).
  final void Function() showPaused;

  /// A track chosen by the user starts a new series of failures.
  Future<void> loadChosen({bool full = false}) {
    failures.resetErrors();
    queue.fullId = full ? queue.currentId : null; // «Ascolta intero» lasts for this one request
    return loader.loadCurrent(play: true);
  }

  /// Starts [ids] from [index] as the list playback comes from; [keepUser] keeps what the user queued.
  Future<void> playQueue(List<QueueId> ids, int index, {bool keepUser = true}) {
    radio.leaveMode();
    return startList(ids, index, keepUser: keepUser);
  }

  /// [playQueue] without leaving the radio mode (the radio's own list).
  Future<void> startList(List<QueueId> ids, int index, {bool keepUser = false}) {
    edit.forgetUndo();
    ps.source = [for (final q in ids) q.value];
    ls.deadLanHosts.clear();
    queue.setItems(ps.source!, startIndex: index, keepUser: keepUser);
    queueChanged();
    return loadChosen();
  }

  Future<void> setShuffleMode(AudioServiceShuffleMode mode) async {
    if (radioNow() != null) return; // a list of stations is never shuffled
    queue.shuffle = mode != AudioServiceShuffleMode.none;
    queueChanged();
    win.refreshSoon();
    republish();
  }

  Future<void> setRepeatMode(AudioServiceRepeatMode mode) async {
    if (radioNow() != null) return;
    queue.repeat = switch (mode) {
      AudioServiceRepeatMode.none => PlayRepeat.off,
      AudioServiceRepeatMode.one => PlayRepeat.one,
      _ => PlayRepeat.all,
    };
    win.refreshSoon();
    republish();
  }

  void setShuffleAndRepeat({required bool shuffle, required PlayRepeat repeat}) {
    final reshuffled = queue.shuffle != shuffle;
    queue.shuffle = shuffle;
    queue.repeat = repeat;
    if (reshuffled) queueChanged();
    win.refreshSoon();
  }

  Future<void> togglePlayPause() async {
    if (queue.currentId == null) return;
    final connecting = radioNow() != null && radio.attempting;
    if (ps.backend == BackendState.playing || (ls.waitingStream && ls.playWhenReady) || connecting) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> play() async {
    final jam = remote();
    if (jam != null) return jam.play();
    if (queue.currentId == null) {
      ls.playOnRestore = true;
      return;
    }
    ls.loadPaused = false;
    ls.playWhenReady = true;
    if (ls.recoverOnPlay && ls.url != null) {
      await streams.recoverFromUrl();
      return;
    }
    if (ls.waitingStream) {
      ls.playWhenReady = true;
      republish();
      return;
    }
    if (ps.current == null ||
        ps.backend == BackendState.idle ||
        ps.backend == BackendState.completed ||
        (ps.backend == BackendState.error && radioNow() == null)) { // a radio resumes below
      // A broken player is opened again where it was.
      final broken = ps.backend == BackendState.error;
      await loader.loadCurrent(play: true, startAt: broken ? ps.position : null, sameTrack: broken);
      return;
    }
    final station = radioNow();
    if (station != null && (radio.retryAt != null || radio.wentStale())) {
      await radio.resume(station, ++ls.token);
      return;
    }
    // Paused on the very end (the backend never said «completed»): ▶ would end
    // the last track again at once and empty the player. Start it over.
    final total = ps.duration;
    if (total != null && ps.position >= total - const Duration(milliseconds: 500)) {
      await seek(Duration.zero);
    }
    await backend.play();
  }

  Future<void> pause() {
    ls.playOnRestore = false;
    if (ls.loadBusy) ls.loadPaused = true;
    final jam = remote();
    final wasPending = ls.playPending;
    if (jam == null) ls.playWhenReady = ls.playPending = false;
    if (jam == null && radioNow() != null && radio.hold()) showPaused();
    // Nothing loaded: a pause must not publish a session out of nothing.
    if ((ls.waitingStream || ps.current == null) && jam == null) {
      if (ls.waitingStream) republish(); // the wanted-to-play state just ended (247.10)
      return Future.value();
    }
    if (wasPending && jam == null) republish();
    return jam?.pause() ?? backend.pause();
  }

  Future<void> stop() async {
    final jam = remote();
    if (jam != null) return jam.pause(); // ending the Jam is its own button
    await failures.goIdle();
  }

  Future<void> seek(Duration position) async {
    final jam = remote();
    if (jam != null) return jam.seek(position);
    if (radioNow() != null || ls.waitingStream) return; // live, or the old file is still loaded
    // A trimmed track only plays [0, length): a seek to its end goes to the next track (just_audio #778).
    final total = ps.duration;
    if (ps.clip != null && total != null && total > Duration.zero) {
      if (position >= total) return skipToNext();
      if (position < Duration.zero) position = Duration.zero;
    }
    // A remote episode may not get there (no network): no place is saved until the player reports it.
    final before = ps.position;
    final c = ps.current;
    if (c != null && PlayableFinder.isRemoteEpisode(c)) ls.seekTo = position;
    ps.position = position;
    final wasPlaying = ps.backend == BackendState.playing;
    final token = ls.token;
    final gen = ++ls.seekGen;
    try {
      await backend.seek(position);
    } on Object {
      ls.seekTo = null;
      ps.position = before;
      rethrow;
    }
    // The karaoke video catches up with the new place before the audio goes on (D-647). While it does,
    // the state shown stays «playing» (no pause/play flicker, no resume point saved).
    final hold = videoGate()?.afterSeek(position);
    // An older seek's wait may still hold the audio paused: this one has nothing to wait for.
    if (hold == null && ls.seekHold) {
      ls.seekHold = false;
      if (ls.playWhenReady && gen == ls.seekGen && token == ls.token) await backend.play();
    }
    if (wasPlaying && hold != null) {
      ls.seekHold = true;
      try {
        await backend.pause();
        await hold.timeout(const Duration(seconds: 3), onTimeout: () => AppLog.w('karaoke video seek late, playing anyway'));
      } finally {
        if (gen == ls.seekGen) ls.seekHold = false;
      }
      // A newer seek or load took over: it is the one to go on.
      if (gen == ls.seekGen && token == ls.token) {
        if (ls.playWhenReady) {
          await backend.play();
        } else {
          showPaused(); // the user paused meanwhile: show it now
        }
      }
    }
    republish();
  }

  Future<void> skipToNext() async {
    final jam = remote();
    if (jam != null) return jam.next();
    if (queue.currentId == null) return;
    final jump = await finder.offlineSkipTarget(back: false);
    if (jump == -1) return;
    if (jump != null) queue.jumpTo(jump);
    var next = jump != null ? queue.currentId : edit.nextInQueue();
    // Past the last station the list starts again.
    if (next == null && queueRadio() != null && queue.items.length > 1) {
      queue.jumpTo(0);
      next = queue.currentId;
    }
    if (next == null) {
      await failures.goIdle();
      return;
    }
    await loadChosen();
  }

  Future<void> skipToPrevious() async {
    final jam = remote();
    if (jam != null) {
      await jam.previous();
      return;
    }
    if (queue.currentId == null) return;
    if (queueRadio() != null) {
      // A live station has no start to go back to: the previous one, wrapping.
      final n = queue.items.length;
      if (n > 1) queue.jumpTo((queue.currentIndex - 1 + n) % n);
    } else if (ps.position > const Duration(seconds: 3)) {
      await seek(Duration.zero);
      return;
    } else {
      final jump = await finder.offlineSkipTarget(back: true);
      if (jump == -1) return;
      if (jump != null) {
        queue.jumpTo(jump);
      } else {
        queue.previous();
        ls.skipBack = true;
      }
    }
    queueChanged(); // the block follows the new current entry
    await loadChosen();
  }

  Future<void> skipToQueueItem(int index, {bool full = false}) async {
    queue.jumpTo(index);
    // The block moved behind the new current entry: lists must see the new order.
    queueChanged();
    await loadChosen(full: full);
  }

  Future<void> skipToQueueItemFull(int index) => skipToQueueItem(index, full: true);
}
