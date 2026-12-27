import 'dart:async';

import 'package:audio_service/audio_service.dart' show AudioProcessingState;

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart';
import 'audio_backend.dart';
import 'track_clip.dart';
import 'episode_bookmarks.dart';
import 'karaoke_link.dart';
import 'listen_tracker.dart';
import 'load_failure_policy.dart';
import 'load_state.dart';
import 'online_entries.dart';
import 'playable_finder.dart';
import 'playback_failure.dart';
import 'player_state.dart';
import 'queue_editor.dart';
import 'radio_session.dart';
import 'resume_point.dart';
import 'stream_loader.dart';
import 'track_loader.dart';
import 'volume_control.dart';
import 'window_control.dart';
import '../../data/repositories/track_write_repository.dart';

/// What the backend tells (state, length, position, a track that ended or joined the next one)
/// and what the player does about it: the track now playing, its listen, the play count, the
/// resume point, the next load. Knows nothing of the handler: it gets what it needs through the constructor.
class PlaybackEvents {
  PlaybackEvents({
    required this.backend,
    required this.trackWrites,
    required this.ps,
    required this.ls,
    required this.edit,
    required this.win,
    required this.volume,
    required this.radio,
    required this.listen,
    required this.bookmarks,
    required this.karaoke,
    required this.failures,
    required this.loader,
    required this.streams,
    required this.online,
    required this.clock,
    required this.radioNow,
    required this.disposed,
    required this.publish,
    required this.showTrack,
  });

  final AudioBackend backend;
  final TrackWriteRepository trackWrites;
  final PlayerState ps;
  final LoadState ls;
  final QueueEditor edit;
  final WindowControl win;
  final VolumeControl volume;
  final RadioSession radio;
  final ListenTracker listen;
  final EpisodeBookmarks bookmarks;
  final KaraokeLink karaoke;
  final LoadFailurePolicy failures;
  final TrackLoader loader;
  final StreamLoader streams;
  final OnlineEntries? Function() online;
  final DateTime Function() clock;
  final RadioEntry? Function() radioNow;
  final bool Function() disposed;
  final void Function(AudioProcessingState processing) publish;

  /// The track now playing changed: screens and the session show it.
  final void Function(Track track) showTrack;

  final positionOut = StreamController<Duration>.broadcast();
  final durationOut = StreamController<Duration?>.broadcast();

  /// The backend's position, as the player shows it: while a stream loads the backend still
  /// reports the old track.
  void onBackendPosition(Duration p) {
    onPosition(p);
    positionOut.add(ls.waitingStream ? Duration.zero : p);
  }

  /// A podcast file's tags or the feed often carry a wrong length: once the
  /// player knows the real one, the library row takes it.
  void onBackendDuration(Duration? d) {
    if (ls.waitingStream) return; // the old track's length
    // The stream has not told its length yet: the one we know stays (K-SV-08).
    if (d == null && ls.url != null && ps.duration != null) return;
    if (radioNow() != null) {
      ps.duration = null; // a live stream has no length
      durationOut.add(null);
      return;
    }
    ps.duration = d;
    durationOut.add(d);
    final t = ps.current;
    if (d == null || t == null || t.kind != kEpisodeKind) return;
    final ms = d.inMilliseconds;
    if (ms <= 0 || (ms - t.durationMs).abs() < 2000) return;
    ps.current = t.copyWith(durationMs: ms);
    trackWrites.setDurationMs(t.id, ms).catchError((Object e, StackTrace st) {
      AppLog.w('could not save the length of "${t.title}"', e, st);
    });
  }

  /// Makes [track] the current one (state, gain, notification).
  void enterTrack(Track track, {bool keepListen = false}) {
    if (disposed()) return;
    ls.seekTo = null;
    listen.enterTrack(keepListen: keepListen);
    if (!keepListen) {
      ps.playCounted = false;
      ls.shadowId = null;
    }
    volume.enterTrack(track);
    ps.position = Duration.zero;
    ps.current = track;
    ps.clip = ls.clip;
    final shown = ps.lengthOf(track);
    ps.duration = shown > 0 ? Duration(milliseconds: shown) : null;
    if (ls.waitingStream) {
      positionOut.add(Duration.zero);
      durationOut.add(ps.duration);
    }
    radio.clearOnAir();
    showTrack(track);
  }

  void onBackendState(BackendState s) {
    // The pause of a seek that waits for the karaoke video is not the user's (it is told when the wait ends).
    if (ls.seekHold && (s == BackendState.paused || s == BackendState.playing)) return;
    final wasPaused = ps.backend == BackendState.paused;
    final wasPlaying = ps.backend == BackendState.playing;
    final wasLive = wasPlaying || ps.backend == BackendState.loading;
    ps.backend = s;
    // A `paused` outside a load is the backend giving up (focus, call, unplug), not the load's stale one.
    if ((s != BackendState.paused && s != BackendState.loading && s != BackendState.ready) || (s == BackendState.paused && !ls.loadBusy)) ls.playPending = false;
    if (ls.waitingStream) {
      if (s != BackendState.completed) publish(AudioProcessingState.loading);
      return;
    }
    final station = radioNow();
    final current = ps.current;
    if (station != null) {
      // A failed (re)connection says idle: the session decides what is shown, the service must not stop.
      if (s == BackendState.idle && radio.attempting) return;
      if (radio.onBackendState(station, s, wasPlaying: wasPlaying, wasLive: wasLive)) return;
    } else if (s == BackendState.error) {
      _onBroken(current, wasPaused);
      return;
    }
    if (wasPlaying && s == BackendState.paused) {
      bookmarks.save();
      listen.flush();
    }
    if (s == BackendState.completed) {
      unawaited(_onCompleted());
      return;
    }
    publish(switch (s) {
      BackendState.idle => AudioProcessingState.idle,
      BackendState.loading => AudioProcessingState.loading,
      BackendState.error => AudioProcessingState.error,
      _ => AudioProcessingState.ready,
    });
  }

  /// A player that broke after its load (a failed load reports itself).
  void _onBroken(Track? current, bool wasPaused) {
    if (ls.loadBusy) {
      ls.errorWhileLoading = true; // the load is still going: it asks when done
      return;
    }
    final url = ls.url;
    if (url != null) {
      if (!url.recovering) {
        bookmarks.save(); // a recovery that fails saves nothing
        streams.onUrlError();
      }
    } else if (current == null) {
      return;
    } else if (wasPaused || !ls.playWhenReady) {
      // Paused (also by the system): the item and its place stay, ▶ opens it again.
      bookmarks.save();
      publish(AudioProcessingState.ready);
    } else if (PlayableFinder.isRemoteEpisode(current)) {
      unawaited(failures.onStreamCut());
    } else if (online()?.isLanId(current.queueId) == true) {
      unawaited(failures.onLanCut());
    } else {
      unawaited(_onFileCut(current).catchError((Object e, StackTrace st) => AppLog.w('could not reopen "${current.title}"', e, st)));
    }
  }

  ({int id, Duration at})? _cut;

  /// Listened since the last break, and the position it was counted up to.
  Duration _heard = Duration.zero, _last = Duration.zero;

  /// Ten seconds really played (not a seek's jump): the broken ones before are forgotten.
  void _countProgress(Duration p) {
    final step = p - _last;
    _last = p;
    if (failures.cuts == 0) {
      _heard = Duration.zero;
    } else if (ps.backend == BackendState.playing && step > Duration.zero && step <= const Duration(seconds: 2)) {
      _heard += step;
      if (_heard >= const Duration(seconds: 10)) failures.cuts = 0;
    }
  }

  /// A file broke while playing (deleted, corrupt, or the next one took the player down with it):
  /// opened again where it was, once; broken again at the same place, it is skipped like a failed load.
  Future<void> _onFileCut(Track t) async {
    _heard = Duration.zero;
    final at = ps.position;
    final before = _cut;
    _cut = (id: t.id, at: at);
    bookmarks.save();
    if (before == null || before.id != t.id || (at - before.at).abs() > const Duration(seconds: 10)) {
      await loader.loadCurrent(play: ls.playWhenReady, startAt: at, sameTrack: true);
      return;
    }
    _cut = null;
    failures.cuts++;
    await failures.onLoadFailure(PlaybackFailureReason.unplayable, t, ls.token, play: ls.playWhenReady);
  }

  Future<void> _onCompleted() async {
    if (ls.handlingCompleted) return;
    ls.handlingCompleted = true;
    final ended = clock();
    try {
      final cur = ps.current;
      if (cur != null && PlayableFinder.isRemoteEpisode(cur) && failures.cutShort(cur)) {
        await failures.failCut(cur);
        return;
      }
      bookmarks.forgetOfFinished();
      final next = edit.nextInQueue(auto: true);
      final stay = win.takePauseAtTrackEnd();
      if (next == null) {
        await failures.goIdle();
      } else {
        await loader.loadCurrent(play: !stay, ended: ended);
      }
      if (stay) win.pausedAtTrackEnd.add(null);
    } finally {
      ls.handlingCompleted = false;
    }
  }

  /// The backend moved on by itself to the track prepared in the window.
  Future<void> onAdvanced() async {
    final ended = clock();
    listen.end();
    final preparedFor = win.window?.id;
    final prepared = win.window?.consume();
    bookmarks.forgetOfFinished();
    final id = edit.nextInQueue(auto: true);
    // The sleep timer was set too late to stop the backend from moving on by
    // itself: the next track has started, so stop it at its very beginning.
    final stay = win.takePauseAtTrackEnd();
    if (prepared == null || id != preparedFor) {
      // The queue changed after the window was set: play what the queue says.
      if (id == null) {
        await failures.goIdle();
      } else {
        await loader.loadCurrent(play: !stay, ended: ended);
      }
      if (stay) win.pausedAtTrackEnd.add(null);
      return;
    }
    failures.resetErrors();
    ls.lastResumeSave = Duration.zero;
    // The old load's late callbacks (a file arriving, a recovery) are not the new track's.
    ls.token++;
    // The gapless next track is a file: an error there is not the old address's.
    ls.url = null;
    ls.recoverOnPlay = ls.errorWhileLoading = false;
    edit.queue.fullId = null; // «Ascolta intero» is for one play only
    ls.clip = clipOf(prepared);
    enterTrack(prepared);
    karaoke.advanced(prepared.id);
    // An online entry joined from its cached file: plays count on its row.
    final entry = online()?.entryOf(QueueId(prepared.id));
    if (entry != null) {
      unawaited(streams.bindShadow(entry.result.indexKey, entry.id, ls.token));
    }
    unawaited(streams.syncPreparer());
    if (stay) {
      await backend.pause();
      await backend.seek(Duration.zero);
      win.pausedAtTrackEnd.add(null);
    }
    publish(AudioProcessingState.ready);
    await win.refresh();
  }

  void onPosition(Duration p) {
    if (ls.waitingStream) return;
    ps.position = p;
    _countProgress(p);
    final target = ls.seekTo;
    if (target != null && (p - target).abs() <= kSeekConfirm) ls.seekTo = null;
    final timing = ps.timing;
    if (timing != null && ps.backend == BackendState.playing && p > timing.pos0) {
      ps.timing = null;
      if (timing.token == ls.token) {
        final now = clock();
        final ms = now.difference(timing.t0).inMilliseconds;
        final end = timing.ended;
        final gap = end == null ? '' : ' gap=${now.difference(end).inMilliseconds}';
        AppLog.i('stream timing key=${timing.key} play=$ms from=${timing.from}$gap');
      }
    }
    final track = ps.current;
    listen.tick(p);
    listen.flushIfDue();
    if (track != null && ps.backend == BackendState.playing && (p - ls.lastResumeSave).abs() >= kResumeSaveEvery) {
      ls.lastResumeSave = p;
      bookmarks.save();
    }
    if (ps.playCounted || track == null || ps.backend != BackendState.playing) return;
    // An online entry counts on its shadow row; radio has none (and no row yet).
    final listenId = track.queueId.isOnline ? ls.shadowId : track.id;
    if (listenId == null) return;
    final total = ps.duration;
    final half = total != null && total > Duration.zero && p * 2 >= total;
    if (half || p >= const Duration(seconds: 30)) {
      ps.playCounted = true;
      trackWrites.registerPlay(listenId).catchError((Object e, StackTrace st) {
        AppLog.w('registerPlay failed', e, st);
      });
      listen.begin(track, listenId);
    }
  }
}
