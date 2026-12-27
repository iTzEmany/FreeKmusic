import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/stream_key.dart';
import '../../data/repositories/track_kinds.dart';
import '../../data/repositories/track_repository.dart';
import '../karaoke_video/karaoke_video_gate.dart';
import 'audio_backend.dart';
import 'episode_bookmarks.dart';
import 'karaoke_link.dart';
import 'listen_tracker.dart';
import 'load_state.dart';
import 'online_entries.dart';
import 'play_queue.dart';
import 'playable_finder.dart';
import 'playback_failure.dart';
import 'radio_session.dart';
import 'resume_point.dart';
import 'stream_loader.dart';
import 'track_clip.dart';

/// Loads the queue's current entry into the backend, in phases: choose the source, prepare the
/// track, load the audio, start it. Knows nothing of the handler: it gets what it needs from its constructor.
class TrackLoader {
  TrackLoader({
    required this.backend,
    required this.queue,
    required this.tracks,
    required this.finder,
    required this.radio,
    required this.listen,
    required this.bookmarks,
    required this.karaoke,
    required this.ls,
    required this.streams,
    required this.online,
    required this.clock,
    required this.state,
    required this.speed,
    required this.position,
    required this.setPosition,
    required this.disposed,
    required this.unpark,
    required this.publish,
    required this.enterTrack,
    required this.windowChanged,
    required this.onLoadFailure,
    required this.goIdle,
    required this.onLoaded,
    required this.takeInterruptedRetry,
    required this.setTiming,
    required this.onLanFailed,
    required this.onStreamGone,
    required this.karaokeSource,
    required this.videoGate,
    required this.onBroke,
  });

  final AudioBackend backend;
  final PlayQueue queue;
  final TrackRepository tracks;
  final PlayableFinder finder;
  final RadioSession radio;
  final ListenTracker listen;
  final EpisodeBookmarks bookmarks;
  final KaraokeLink karaoke;
  final LoadState ls;
  final StreamLoader streams;
  final OnlineEntries? Function() online;
  final DateTime Function() clock;
  final BackendState Function() state;
  final double Function() speed;
  final Duration Function() position;
  final void Function(Duration p) setPosition;
  final bool Function() disposed;
  final void Function() unpark;
  final void Function(AudioProcessingState processing) publish;
  final void Function(Track track, {bool keepListen}) enterTrack;

  /// The backend's window of the next track is stale: made again.
  final void Function() windowChanged;
  final Future<void> Function(
    PlaybackFailureReason reason,
    Track? track,
    int token, {
    bool play,
  })
  onLoadFailure;
  final Future<void> Function() goIdle;

  /// A track loaded: the run of failures starts over.
  final void Function() onLoaded;

  /// Whether a load cut by something other than a newer request may be asked again (twice at most).
  final bool Function() takeInterruptedRetry;
  final void Function(LoadTiming? timing) setTiming;
  final void Function(QueueId id)? Function() onLanFailed;
  final void Function(Track row)? Function() onStreamGone;
  final Future<String?> Function(Track track, String? streamKey)? Function() karaokeSource;
  final KaraokeVideoGate? Function() videoGate;

  /// The player broke while a load was finishing: told again once it is over.
  final void Function() onBroke;

  /// [ended]: when the track before ended by itself (for the gap of the timing line).
  Future<void> loadCurrent({
    required bool play,
    Duration? startAt,
    DateTime? ended,
    bool sameTrack = false, // a reload of the playing track: its listen goes on
    bool cold = false, // start-up restore: a failure is logged, not skipped nor shown (D-679)
  }) async {
    if (disposed()) return;
    final plan = _beginLoad(play, startAt, ended, sameTrack, cold);
    final token = plan.token;
    final id = queue.currentId;
    if (id == null) {
      ls.loadBusy = false;
      await goIdle();
      return;
    }
    // A cold restore that fails is only logged, unless a ▶ came meanwhile (D-679).
    ls.coldToken = cold ? token : -1;
    // No await for a radio or LAN entry: it loads in this very turn, as before the split.
    final chosen = _chooseSource(plan, id);
    if (chosen is bool) {
      if (!chosen) return;
    } else {
      // The check lives in a helper: a microtask may have started a newer load before we resume.
      if (!await chosen || token != ls.token) return;
    }
    _prepareTrack(plan);
    try {
      if (await _loadSource(plan) && token == ls.token) {
        ls.errorWhileLoading = false; // a break heard before the audio was in is the old one's
        await _startPlayback(plan);
      }
    } on Object catch (e, st) {
      await _onLoadError(plan, e, st);
    } finally {
      // The cold restore is over: later cuts and stream restarts are a normal playback's (D-679).
      if (ls.coldToken == token) ls.coldToken = -1;
      if (token == ls.token) {
        ls.waitingStream = ls.loadBusy = false;
        final broke = ls.errorWhileLoading;
        ls.errorWhileLoading = false;
        if (broke) onBroke();
      }
    }
  }

  /// Phase 0: a newer load supersedes the old one, and the state of the wait starts over.
  LoadPlan _beginLoad(bool play, Duration? startAt, DateTime? ended, bool sameTrack, bool cold) {
    final token = ++ls.token;
    ls.seekGen++;
    ls.seekHold = false;
    ls.loadStartAt = startAt;
    ls.loadSameTrack = sameTrack;
    final plan = LoadPlan(token, play, startAt, ended, sameTrack, cold, ls.skipBack);
    ls.skipBack = false;
    ls.playOnRestore = false;
    unpark(); // another track: the real state is shown, the wait starts again
    ls.waitingStream = false;
    ls.loadBusy = true;
    ls.loadPaused = false;
    ls.playPending = false;
    ls.url = null;
    ls.recoverOnPlay = ls.errorWhileLoading = false;
    ls.playWhenReady = play;
    radio.cancelTimers();
    return plan;
  }

  /// Phase 1, choose the source: what the queue entry [id] is and the track to play.
  /// False when a newer load took over or the track is not there (already reported).
  /// A [Future] only when the library is read (a radio or LAN entry decides at once).
  FutureOr<bool> _chooseSource(LoadPlan plan, int id) {
    final isOnline = QueueId(id).isOnline;
    final entry = isOnline ? online()?.entryOf(QueueId(id)) : null;
    plan.id = id;
    plan.isOnline = isOnline;
    plan.radio = isOnline ? online()?.radioOf(QueueId(id)) : null;
    plan.lan = isOnline ? online()?.lanOf(QueueId(id)) : null;
    if (isOnline && entry == null) return _chosen(plan, null, null, online()?.trackOf(QueueId(id)));
    return _lookupTrack(plan, id, entry);
  }

  Future<bool> _lookupTrack(LoadPlan plan, int id, OnlineEntry? entry) async {
    // Downloaded since it was queued (D-81): the library file plays, not a stream.
    final libId = entry == null ? null : await finder.downloadedId(entry.result);
    final libTrack = libId == null ? null : await tracks.getById(libId);
    final track =
        libTrack ??
        (plan.isOnline ? online()?.trackOf(QueueId(id)) : await tracks.getById(id));
    return _chosen(plan, libTrack == null ? entry : null, libTrack, track);
  }

  FutureOr<bool> _chosen(LoadPlan plan, OnlineEntry? entry, Track? libTrack, Track? track) {
    if (plan.token != ls.token) return false;
    if (track == null) {
      return onLoadFailure(PlaybackFailureReason.notInLibrary, null, plan.token, play: plan.play).then((_) => false);
    }
    plan.entry = entry;
    plan.libTrack = libTrack;
    plan.track = track;
    return true;
  }

  /// Phase 2, prepare: the track becomes the current one and the item goes out (no await in here).
  void _prepareTrack(LoadPlan plan) {
    final track = plan.track, entry = plan.entry;
    // The track we are leaving keeps its place (long tracks only).
    if (!plan.sameTrack) listen.end();
    bookmarks.save();
    ls.seekTo = null;
    ls.lastResumeSave = Duration.zero;
    // An explicit position (restoring a session) wins over the bookmark.
    // Streams have neither a bookmark nor ReplayGain.
    final streamKey = entry != null
        ? entry.result.indexKey
        : (track.kind == kStreamKind || track.kind == kEpisodeKind
              ? keyOfStreamPath(track.path)
              : null);
    plan.streamKey = streamKey;
    // A podcast episode not downloaded: the feed's address plays as it is (a YouTube Music one has a stream key).
    plan.directUrl =
        streamKey == null &&
        track.kind == kEpisodeKind &&
        isRemoteEpisodePath(track.path);
    plan.t0 = clock();
    // A stream's line is set once its source is known (in the load).
    setTiming(
      !plan.sameTrack && plan.play && plan.radio == null && streamKey == null
          ? plan.timingOf('track:${track.id}', 'file')
          : null,
    );
    // The part that plays (D-1062): a whole file, a radio or a LAN entry have none. «Ascolta intero» (a flag of the
    // queue entry, kept while it is the one loading) plays the whole file this time.
    if (queue.fullId != plan.id) queue.fullId = null;
    final playsClip = plan.radio == null && plan.lan == null && !plan.directUrl && queue.fullId == null;
    final clip = playsClip ? clipOf(track) : null;
    plan.clip = ls.clip = clip;
    // A saved position past the end of the part that plays (a stale one) is not used.
    final startAt = plan.startAt;
    final length = clip == null ? track.durationMs : clipLengthMs(clip, track.durationMs);
    final startOk =
        startAt != null &&
        startAt > Duration.zero &&
        !isPastEnd(startAt, length);
    plan.start = startOk
        ? startAt
        : ((plan.isOnline && plan.libTrack == null) ||
                  (streamKey != null && track.kind != kEpisodeKind)
              ? null
              : _resumeIn(track, clip));
    // Before the item goes out: «Caricamento…» only while waiting for the file (no awaits up to the stream branch).
    if (streamKey != null) {
      ls.waitingStream = true;
      ls.playWhenReady = plan.play;
    }
    enterTrack(track, keepListen: plan.sameTrack);
    plan.synced = streams.syncPreparer();
    unawaited(plan.synced);
    publish(AudioProcessingState.loading);
  }

  /// The saved place (absolute, in the file's timeline) as a start in the part that plays; null when there is none or it is outside (R-390).
  Duration? _resumeIn(Track track, Clip? clip) {
    final saved = resumeStartFor(track.resumePositionMs);
    if (saved == null || clip == null) return saved;
    final start = inClip(saved, clip, track.durationMs);
    return start > Duration.zero ? start : null;
  }

  /// Phase 3, load the audio into the backend from the source the plan names. False when a newer load took over.
  Future<bool> _loadSource(LoadPlan plan) async {
    final token = plan.token, track = plan.track;
    // A ready backing track plays instead of the file or the stream (after the «loading» state is out).
    if (plan.radio == null && plan.lan == null) {
      if (!await _loadKaraoke(plan) || token != ls.token) return false;
    } else {
      karaoke.set(path: null);
    }
    if (plan.radio != null) {
      await _loadRadio(plan.radio!, plan.play);
    } else if (plan.lan != null) {
      if (!await streams.loadLan(plan.lan!, token)) return false;
    } else if (plan.baseLoaded) {
      final entry = plan.entry, streamKey = plan.streamKey;
      if (entry != null && streamKey != null && ls.shadowId == null) {
        await streams.bindShadow(streamKey, entry.id, token);
      }
    } else if (plan.streamKey != null) {
      if (!await streams.loadStreamed(plan)) return false;
    } else if (plan.directUrl) {
      if (!await streams.loadDirect(track, token)) return false;
    } else {
      await backend.load(track.path, clip: plan.clip);
    }
    return token == ls.token;
  }

  /// The backing track, if any: a base that cannot play is not a failed track (the normal path takes over).
  Future<bool> _loadKaraoke(LoadPlan plan) async {
    final token = plan.token;
    var base = await karaokeSource()?.call(plan.track, plan.streamKey);
    if (token != ls.token) return false;
    if (base != null) {
      try {
        await backend.load(base, clip: plan.clip);
        plan.baseLoaded = true;
      } on BackendException catch (e, st) {
        if (token != ls.token) return false;
        AppLog.w('karaoke base failed, playing the original', e, st);
        base = null;
      }
    }
    karaoke.set(path: base);
    return true;
  }

  Future<void> _loadRadio(RadioEntry entry, bool play) {
    radio.busy = true;
    if (play) radio.notifyStart(entry.station);
    return backend.loadUri(radio.streamUri(entry.station));
  }

  /// Phase 4, start: rate, place, then play or pause what was loaded.
  Future<void> _startPlayback(LoadPlan plan) async {
    final token = plan.token, track = plan.track, start = plan.start;
    // Some backends forget the rate when a new file is loaded. A live
    // stream cannot be sped up: it plays at 1× until a track comes.
    if (plan.radio != null) {
      radio.busy = false;
      if (speed() != 1.0) await backend.setSpeed(1.0);
    } else if (speed() != 1.0) {
      await backend.setSpeed(speed());
    }
    if (start != null && start > Duration.zero) {
      await backend.seek(start);
      setPosition(start); // a paused backend emits no position
    }
    onLoaded();
    bookmarks.noSaveId = null;
    if (plan.playNow && !ls.loadPaused) {
      // A karaoke video starts together with the audio (D-647): the wait looks like a stream
      // load, so a pause or ▶ meanwhile only sets the wish.
      final hold = videoGate()?.beforePlay(track, start ?? Duration.zero);
      if (hold != null) {
        ls.waitingStream = true;
        publish(AudioProcessingState.loading);
        await hold.timeout(const Duration(seconds: 10), onTimeout: () => AppLog.w('karaoke video late, playing anyway'));
        if (token != ls.token) return;
        ls.waitingStream = false;
        publish(AudioProcessingState.ready);
        plan.playNow = ls.playWhenReady;
      }
    }
    // A backend that was playing keeps playing a newly loaded file.
    if (plan.playNow && !ls.loadPaused) {
      ls.playPending = state() != BackendState.playing; // already playing: no event will clear it
      await backend.play();
    } else {
      ls.playPending = false;
      await backend.pause();
    }
    windowChanged(); // the load dropped the backend's window
    // Loaded and started: a backend error from here on is a playback error, not a load one.
    if (token == ls.token) ls.waitingStream = ls.loadBusy = false;
    if (plan.radio != null && token == ls.token) radio.republish(); // «connecting» is over
  }

  /// A load that threw: a newer load, a retry, or the failure the user is told of.
  Future<void> _onLoadError(LoadPlan plan, Object e, StackTrace st) async {
    final token = plan.token, track = plan.track, lan = plan.lan, station = plan.radio, streamKey = plan.streamKey;
    // A load replaced by a newer one is not a failure (just_audio: «Loading interrupted»).
    // Only a superseded load: the text of an error says nothing (a network drop may say «interrupted»).
    if (token != ls.token) {
      AppLog.d('load superseded: $e');
      return;
    }
    if (e is! BackendException) Error.throwWithStackTrace(e, st);
    // Cut by something that is not a newer request of ours: the file is not at fault, so ask again a few times
    // (the failed attempt's position 0 must not overwrite the bookmark); past that it is a failure like any other.
    if (e.interrupted && takeInterruptedRetry()) {
      bookmarks.noSaveId = track.id;
      AppLog.w('load interrupted, asking again: ${e.message}');
      await loadCurrent(play: ls.playWhenReady, startAt: plan.startAt, ended: plan.ended, sameTrack: plan.sameTrack, cold: plan.cold);
      return;
    }
    AppLog.w('load failed: ${e.message}');
    if (lan != null) {
      ls.deadLanHosts.add(lan.uri.authority);
      onLanFailed()?.call(QueueId(plan.id));
    }
    if (station != null) {
      radio.loadFailed(station, token);
      return;
    }
    var offline = false; // the stream could not be fetched for lack of network
    var ageGated = false; // age-restricted video with no audio-only substitute
    if (streamKey != null && e is StreamNotReady) {
      offline = e.offline;
      // The probe said online but the fetch found no network: pass over it like an offline skip.
      if (offline && !ls.isQuiet(token) && await finder.jumpToAvailable(back: plan.back, play: ls.playWhenReady, token: token)) return;
      ageGated = e.ageRestricted;
      if (e.gone && track.kind == kStreamKind && track.saved) onStreamGone()?.call(track);
      plan.playNow = ls.playWhenReady;
    }
    final streamed = streamKey != null || plan.directUrl;
    final reason = offline
        ? PlaybackFailureReason.networkUnavailable
        : ageGated
        ? PlaybackFailureReason.ageRestricted
        : track.kind == kEpisodeKind && streamed
        ? PlaybackFailureReason.episodeUnavailable
        : (plan.isOnline && plan.libTrack == null) || streamed
        ? PlaybackFailureReason.onlineUnavailable
        : e.fileMissing
        ? PlaybackFailureReason.fileMissing
        : PlaybackFailureReason.unplayable;
    await onLoadFailure(reason, track, token, play: plan.playNow);
  }

}
