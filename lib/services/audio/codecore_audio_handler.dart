import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart' show ValueListenable;

import '../../core/audio/audio_prefs.dart';
import '../../core/audio/queue_id.dart';
import '../../core/online/yt_types.dart';
import '../../core/radio/radio_station.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/play_history_repository.dart';
import '../../data/repositories/track_repository.dart';
import '../karaoke_video/karaoke_video_gate.dart';
import '../stream/stream_preparer.dart';
import 'audio_backend.dart';
import 'episode_bookmarks.dart';
import 'equalizer.dart';
import 'karaoke_link.dart';
import 'listen_tracker.dart';
import 'load_failure_policy.dart';
import 'load_state.dart';
import 'media_browse_tree.dart';
import 'media_control_labels.dart';
import 'media_session_publisher.dart';
import 'next_window.dart';
import 'online_entries.dart';
import 'play_controls.dart';
import 'play_queue.dart';
import 'playable_finder.dart';
import 'playback_events.dart';
import 'playback_failure.dart';
import 'player_state.dart';
import 'queue_editor.dart';
import 'radio_session.dart';
import 'remote_link.dart';
import 'remote_transport.dart';
import 'resume_restorer.dart';
import 'stream_loader.dart';
import 'track_loader.dart';
import 'volume_control.dart';
import 'window_control.dart';
import '../../data/repositories/stream_row_repository.dart';
import '../../data/repositories/track_write_repository.dart';

export 'playback_failure.dart';

/// The player the system and the app talk to. A facade: each group of behavior (loading, failures,
/// the session shown to the system, the queue edits, the backend's events, the transport buttons,
/// volume, the next-track window, restore, the Jam link) lives in its own collaborator in this folder.
class CodecoreAudioHandler extends BaseAudioHandler with SeekHandler {
  CodecoreAudioHandler(
    AudioBackend backend,
    this._queue,
    this._tracks, {
    required this.streamRows,
    required this.trackWrites,
    required this.onError,
    this.coverPathFor,
    this.history,
    this.onEpisodeHeard,
    this.onEpisodeResumed,
    this.online,
    StreamPreparer? preparer,
    this.onRadioStart,
    this.audioPermission,
    DateTime Function()? clock, Timer Function(Duration, void Function())? pendingTimer,
    this.stopServiceWhenIdle = false,
    this.idleParkAfter = const Duration(minutes: 30),
  }) : _clock = clock ?? DateTime.now, _ls = LoadState(timer: pendingTimer),
       _backend = backend,
       _window = backend is GaplessCapable ? NextWindow(_queue, backend as GaplessCapable) : null {
    _ls.onPendingExpired = () => _publish(playbackState.value.processingState); _subs
      ..add(_backend.state.listen(_ev.onBackendState))
      ..add(_backend.position.listen(_ev.onBackendPosition))
      ..add(_backend.duration.listen(_ev.onBackendDuration))
      ..add(_backend.streamTitle.listen(_radio.onStreamTitle))
      ..add(_queueController.stream.listen((_) => unawaited(_streams.syncPreparer())));
    this.preparer = preparer;
    online?.keep = () => _edit.inUse; // the registry never drops what is queued or playing
    if (backend is GaplessCapable) {
      _subs.add((backend as GaplessCapable).advanced.listen((_) => unawaited(_ev.onAdvanced())));
    }
  }

  static const maxConsecutiveErrors = LoadFailurePolicy.maxConsecutiveErrors;

  /// Waits before the 1st, 2nd and 3rd new attempt when a radio stream drops.
  static const radioRetryDelays = RadioSession.retryDelays;

  /// A radio paused for longer has lost its stream: resuming connects again.
  static const radioResumeAfter = RadioSession.resumeAfter;

  /// Playback speed limits (the handler keeps the speed so every new track gets it again).
  static const minSpeed = 0.5, maxSpeed = 2.0;

  /// ReplayGain factor of a track's gain in dB (see [VolumeControl.gainFactor]).
  static double gainFactor(double? db) => VolumeControl.gainFactor(db);

  /// Android: after [idleParkAfter] paused the session goes `idle`, which stops
  /// the service and removes the notification (R-228). Elsewhere there is no service to stop.
  final bool stopServiceWhenIdle;
  final Duration idleParkAfter;

  final AudioBackend _backend;
  final PlayHistoryRepository? history;

  /// Told once per session when a podcast episode (track kind 1) has been
  /// listened to from 95 % on, or to its end. The handler writes nothing about
  /// podcasts itself (their rows are told through this and [onEpisodeResumed]),
  /// but it plays the rows of episodes not downloaded, from their address.
  final FutureOr<void> Function(int trackId)? onEpisodeHeard;

  /// Told once per listen when an episode gets a new bookmark: it may have been marked as
  /// heard before, and listening again takes that mark away.
  final FutureOr<void> Function(int trackId)? onEpisodeResumed;

  /// Streamed (not owned) entries of the queue, which have negative ids.
  /// Null: the queue holds only library tracks.
  final OnlineEntries? online;

  /// Downloads online entries and `kind = 2` rows into the cache; null: they cannot play.
  /// Set by main once the providers exist, before any queue is restored.
  StreamPreparer? get preparer => _preparer;
  set preparer(StreamPreparer? p) {
    _preparer?.phases.removeListener(_win.onPhases);
    _preparer = p;
    p?.phases.addListener(_win.onPhases);
  }

  StreamPreparer? _preparer;

  /// The library track already holding an online result (a download), if any
  /// (D-81). Set by main; null: every online entry streams.
  Future<int?> Function(YtResult)? libraryIdOf;

  /// [libraryIdOf] for many results at once (one DB read); null: [libraryIdOf] is asked per result.
  Future<List<int?>> Function(List<YtResult>)? libraryIdsOf;

  /// Tells the preparer again what is queued: a song downloaded or promoted
  /// meanwhile must not be prefetched (K-02).
  Future<void> resyncPreparer() => _streams.syncPreparer();

  /// Looks again for the shadow row of the streamed track now playing (the
  /// player's «Riprova»): asks the preparer for the file again, then binds the row.
  Future<void> retryShadow() => _streams.retryShadow();

  /// The queue entry now playing (an online entry keeps its own id even when
  /// its library file plays).
  QueueId? get currentQueueId => switch (_queue.currentId) { final id? => QueueId(id), null => null };

  /// Told (without waiting) each time a radio station starts, not on a
  /// reconnection: the click Radio Browser asks for, the «last played» of a
  /// saved station.
  final void Function(RadioStation station)? onRadioStart;
  final DateTime Function() _clock;
  final NextWindow? _window;
  final PlayQueue _queue;
  final TrackRepository _tracks;
  final StreamRowRepository streamRows;
  final TrackWriteRepository trackWrites;
  final void Function(PlaybackFailure failure) onError;

  /// Whether audio files may be read now (null = always, desktop). Asked when a local file fails to load (D-678).
  final Future<bool> Function()? audioPermission;

  /// Told (without waiting) when a SAVED stream row cannot play because YouTube no longer has the video.
  void Function(Track row)? onStreamGone;

  /// A LAN entry («Continua qui») could not be loaded or broke while playing; called once per failure.
  void Function(QueueId id)? onLanFailed;

  /// The «Alta qualità» karaoke hook: the backing-track file to play instead of [track]'s own
  /// (null = the normal path). [streamKey] is the stream cache key for a streamed track.
  Future<String?> Function(Track track, String? streamKey)? karaokeSource;

  /// The karaoke video's hold on the audio (D-647): null, or a null answer, means no wait.
  KaraokeVideoGate? videoGate;

  final _karaoke = KaraokeLink();

  /// The backing track the current item plays, or null when it plays its own file.
  String? get karaokePath => _karaoke.path;

  /// Told which backing-track files are in use (playing or prepared), to keep them in the cache.
  void Function(Set<String> paths)? get onKaraokeInUse => _karaoke.onInUse;
  set onKaraokeInUse(void Function(Set<String> paths)? f) => _karaoke.onInUse = f;

  /// The karaoke source changed for the current track (base ready, Base/Originale, karaoke on/off):
  /// the prepared next track is made again, and the current one loads again at the same position and
  /// play state when it plays something other than [wanted] (the base file, null = its own file).
  Future<void> karaokeChanged(String? wanted) async {
    _win.changed();
    if (!_karaoke.needsReload(wanted, hasCurrent: _ps.current != null, isRadio: isRadio)) return;
    final busy = _ls.loadBusy;
    await _loader.loadCurrent(
      play: busy ? _ls.playWhenReady && !_ls.loadPaused : _ps.backend == BackendState.playing,
      startAt: busy ? _ls.loadStartAt : _ps.position,
      sameTrack: busy ? _ls.loadSameTrack : true,
    );
  }

  final String? Function(Track track)? coverPathFor;
  final List<StreamSubscription<Object?>> _subs = [];
  final _trackController = StreamController<Track?>.broadcast();
  final _queueController = StreamController<void>.broadcast();

  final _ps = PlayerState();
  final LoadState _ls;
  RemoteTransport? get _remote => _link.transport;

  /// The listening history (`plays`) is written only while this is on.
  bool recordHistory = true;
  // Set by dispose(): a load or a track end still in flight must not add to the closed streams.
  bool _disposed = false;

  late final _bookmarks = EpisodeBookmarks(
    current: () => _ps.current,
    position: () => _ps.position,
    seeking: () => _ls.seekTo != null,
    lengthOf: _ps.lengthOf, offset: () => _ps.clip?.startMs ?? 0,
    setResumePosition: trackWrites.setResumePosition,
    onEpisodeHeard: onEpisodeHeard,
    onEpisodeResumed: onEpisodeResumed,
  );
  late final _listen = ListenTracker(
    history: history,
    recordHistory: () => recordHistory,
    isPlaying: () => _ps.backend == BackendState.playing,
    speed: () => _ps.speed,
    now: DateTime.now,
  );

  // The collaborators: each gets values and functions, never the handler.
  late final PlayableFinder _finder = PlayableFinder(
    queue: _queue, tracks: _tracks, current: () => _ps.current, online: () => online, preparer: () => preparer,
    libraryIdOf: () => libraryIdOf, libraryIdsOf: () => libraryIdsOf, karaoke: _karaoke,
    karaokeSource: () => karaokeSource, videoGate: () => videoGate, loadToken: () => _ls.token, isQuiet: _ls.isQuiet,
    playWhenReady: () => _ls.playWhenReady, stayStill: _failures.stayStill, goIdle: _failures.goIdle,
    loadCurrent: _load, queueChanged: () => _queueController.add(null),
    onFailure: (title) => onError(PlaybackFailure(title, PlaybackFailureReason.networkUnavailable)),
  );

  Future<void> _load({required bool play}) => _loader.loadCurrent(play: play);

  /// There is a loaded track to reopen: not idle, ended or failed.
  bool get canReopen => _ps.current != null && switch (_ps.backend) {
    BackendState.idle || BackendState.completed || BackendState.error => false,
    _ => true,
  };

  /// Opens the current track again where it is (the desktop output died in a suspend, F-810).
  Future<void> reopenCurrent({required bool play}) => _loader.loadCurrent(play: play, startAt: _ps.position, sameTrack: true);

  late final LoadFailurePolicy _failures = LoadFailurePolicy(
    backend: _backend, queue: _queue, ls: _ls, radio: _radio, listen: _listen, bookmarks: _bookmarks,
    online: () => online, current: () => _ps.current, position: () => _ps.position, lengthOf: _ps.lengthOf,
    disposed: () => _disposed, unpark: _session.unpark, publish: _publish, clearWindow: () => _window?.clear(),
    dropCurrent: () {
      _ps.current = null;
      _radio.clearOnAir();
      _ps.position = Duration.zero;
      _trackController.add(null);
      mediaItem.add(null);
    },
    nextInQueue: ({bool auto = false}) => _edit.nextInQueue(auto: auto), loadCurrent: _load, onError: onError, audioPermission: () => audioPermission,
    onLanFailed: () => onLanFailed,
  );

  late final StreamLoader _streams = StreamLoader(
    backend: _backend, queue: _queue, streamRows: streamRows, finder: _finder, ls: _ls, online: () => online,
    preparer: () => preparer, onLoadFailure: _failures.onLoadFailure, windowChanged: _win.changed,
    state: () => _ps.backend, speed: () => _ps.speed, position: () => _ps.position, current: () => _ps.current,
    setTiming: (t) => _ps.timing = t,
  );

  late final TrackLoader _loader = TrackLoader(
    backend: _backend, queue: _queue, tracks: _tracks, finder: _finder, radio: _radio, listen: _listen,
    bookmarks: _bookmarks, karaoke: _karaoke, ls: _ls, streams: _streams, online: () => online, clock: _clock,
    state: () => _ps.backend, speed: () => _ps.speed, position: () => _ps.position,
    setPosition: (p) => _ps.position = p, disposed: () => _disposed, unpark: _session.unpark, publish: _publish,
    enterTrack: (t, {keepListen = false}) => _ev.enterTrack(t, keepListen: keepListen), windowChanged: _win.changed, onLoadFailure: _failures.onLoadFailure,
    goIdle: _failures.goIdle, onLoaded: _failures.onLoaded, takeInterruptedRetry: _failures.takeInterruptedRetry,
    setTiming: (t) => _ps.timing = t, onLanFailed: () => onLanFailed, onStreamGone: () => onStreamGone,
    karaokeSource: () => karaokeSource, videoGate: () => videoGate,
  );

  late final _session = MediaSessionPublisher(
    showItem: mediaItem.add, showState: playbackState.add, lastState: () => playbackState.value, queue: _queue,
    online: () => online, browse: () => browse, coverPathFor: (t) => coverPathFor?.call(t),
    loadingLabel: () => loadingLabel(), controlLabels: () => controlLabels(), onAir: () => _radio.onAir, current: () => _ps.current,
    duration: () => _ps.duration, position: () => _ps.position, speed: () => _ps.speed, backendState: () => _ps.backend,
    waitingStream: () => _ls.waitingStream, wantsToPlay: () => (_ls.waitingStream || _ls.playPending) && _ls.playWhenReady && !_ls.loadPaused, loadingStream: () => loadingStream, isRadio: () => isRadio,
    hasRemote: () => _remote != null, disposed: () => _disposed, saveBookmarks: () => _bookmarks.save(),
    setPlayContext: (kind, name) => setPlayContext(kind, name), playQueue: playQueue, playStations: playStations,
    stopServiceWhenIdle: stopServiceWhenIdle, idleParkAfter: idleParkAfter,
  );

  late final _link = RemoteLink(
    showItem: mediaItem.add, showState: playbackState.add, isRadio: () => isRadio, stopRadioForJam: _stopRadioForJam,
    resetIdle: _session.resetIdle, forgetPlayOnRestore: () => _ls.playOnRestore = false, current: () => _ps.current,
    toMediaItem: _toMediaItem, publish: _publish, controlLabels: () => controlLabels(),
  );

  late final _restorer = ResumeRestorer(
    leaveRadio: _radio.leaveMode, setSource: (ids) => _ps.source = ids, queueChanged: () => _queueController.add(null),
    forgetDeadLanHosts: () => _ls.deadLanHosts.clear(), playOnRestore: () => _ls.playOnRestore,
    loadCurrent: _loader.loadCurrent,
    setItems: (ids, i, ahead) => _queue.setItems(ids, startIndex: i, alreadyShuffled: true, userAhead: ahead),
  );

  late final _edit = QueueEditor(
    queue: _queue, ls: _ls, ps: _ps, online: () => online, queueChanged: () => _queueController.add(null),
    refreshWindow: () => _win.refresh(), loadCurrent: _load, trackChanged: _showTrack,
  );

  late final WindowControl _win = WindowControl(
    window: _window, backend: _backend, ps: _ps, ls: _ls, resolve: (id) => _finder.nextFile(id), volumeFor: (t) => _vol.volumeFor(t),
  );

  late final VolumeControl _vol = VolumeControl(backend: _backend, windowVolumeChanged: () => _win.volumeChanged());

  late final _ev = PlaybackEvents(
    backend: _backend, trackWrites: trackWrites, ps: _ps, ls: _ls, edit: _edit, win: _win, volume: _vol, radio: _radio,
    listen: _listen, bookmarks: _bookmarks, karaoke: _karaoke, failures: _failures, loader: _loader, streams: _streams,
    online: () => online, clock: _clock, radioNow: () => _radioNow, disposed: () => _disposed, publish: _publish,
    showTrack: _showTrack,
  );

  late final _ctl = PlayControls(
    backend: _backend, queue: _queue, ps: _ps, ls: _ls, edit: _edit, finder: _finder, loader: _loader,
    streams: _streams, radio: _radio, failures: _failures, win: _win, remote: () => _remote, radioNow: () => _radioNow,
    queueRadio: () => _queueRadio, videoGate: () => videoGate, queueChanged: () => _queueController.add(null),
    republish: () => _publish(playbackState.value.processingState),
    showPaused: () => _ev.onBackendState(BackendState.paused),
  );

  late final RadioSession _radio = RadioSession(
    backend: _backend, queue: _queue, online: () => online, nowPlaying: () => _radioNow, queueRadio: () => _queueRadio,
    loadToken: () => _ls.token, startList: (ids, index) => _ctl.startList(ids, index),
    publishLoading: () => _publish(AudioProcessingState.loading), goIdle: () => unawaited(_failures.goIdle()),
    onFailure: (station) => onError(PlaybackFailure(station.name, PlaybackFailureReason.radioUnavailable)),
    onAirChanged: () {
      final t = _ps.current;
      if (t != null && _remote == null) mediaItem.add(_toMediaItem(t));
    },
    now: () => _clock(), onRadioStart: onRadioStart,
  );

  /// The station playing now, if the current entry is a radio.
  RadioEntry? get _radioNow {
    final id = _ps.current?.id;
    return id == null || !QueueId(id).isOnline ? null : online?.radioOf(QueueId(id));
  }

  /// Whether the current entry is a live radio (no length, no seeking).
  bool get isRadio => _radioNow != null;

  /// The station the queue points at, even while nothing is loaded (after an
  /// error or while switching): navigation must not depend on the current track.
  RadioEntry? get _queueRadio {
    final id = _queue.currentId;
    return id == null ? null : online?.radioOf(QueueId(id));
  }

  /// What the station says is on air, or null.
  String? get onAir => _radio.onAir;
  Stream<String?> get onAirStream => _radio.onAirStream;

  /// Sleep timer "end of track": the next track is loaded but not started.
  bool get pauseAtTrackEnd => _win.pauseAtTrackEnd;
  set pauseAtTrackEnd(bool value) => _win.pauseAtTrackEnd = value;

  /// Fires when [pauseAtTrackEnd] has been honoured (or playback ended with
  /// it on), so the sleep timer can clear its state.
  Stream<void> get pausedAtTrackEnd => _win.pausedAtTrackEnd.stream;

  TransitionMode get transition => _win.transition;

  /// Chooses how tracks follow each other. Takes effect from the next join.
  Future<void> setTransition(TransitionMode mode, {bool plainInAlbum = false, int crossfadeSeconds = 6}) =>
      _win.setTransition(mode, plainInAlbum: plainInAlbum, crossfadeSeconds: crossfadeSeconds);

  double get speed => _ps.speed;
  double get volume => _vol.base;

  /// Every change of the base volume (slider, sleep-timer fade, MPRIS).
  Stream<double> get volumeStream => _vol.changes.stream;

  /// Volume asked from outside the app (MPRIS): the UI owner applies it so
  /// the slider and the saved setting follow.
  Stream<double> get volumeRequests => _vol.requests.stream;
  void requestVolume(double v) => _vol.request(v);
  Future<void> setVolume(double v) => _vol.set(v);

  /// ReplayGain: scale the volume down for loud tracks (never above 1.0).
  Future<void> setNormalize(bool enabled) => _vol.setNormalize(enabled);

  /// 0.5×–2×, tone unchanged (mpv `scaletempo`, ExoPlayer pitch 1.0).
  @override
  Future<void> setSpeed(double value) async {
    final v = value.clamp(minSpeed, maxSpeed).toDouble();
    if (v == _ps.speed) return;
    _ps.speed = v;
    // A live stream stays at 1×; the rate comes back with the next track.
    if (!isRadio) await _backend.setSpeed(v);
    _publish(playbackState.value.processingState);
  }

  /// The main player's equalizer, or null where there is none.
  Equalizer? get equalizer => _backend.equalizer;
  Track? get currentTrack => _ps.current;
  Duration get wholePlayShift => _ps.wholePlayShift(_queue.fullId); // see PlayerState
  Stream<Track?> get currentTrackStream => _trackController.stream;
  Stream<void> get queueChanges => _queueController.stream;
  Stream<Duration> get positionStream => _ev.positionOut.stream;
  Stream<Duration?> get durationStream => _ev.durationOut.stream;
  BackendState get backendState => _ps.backend;
  bool get isPlaying => _ps.backend == BackendState.playing;

  /// Local playback is asked to run (also while loading or just resumed), not
  /// only what the backend reports now.
  bool get wantsPlay =>
      _remote == null && _queue.currentId != null && _ls.playWhenReady && (_ps.current != null || _ls.loadBusy);

  /// A Jam or other remote transport owns playback.
  bool get hasRemote => _remote != null;
  List<QueueId> get queueIds => [for (final i in _queue.items) QueueId(i)]; // a snapshot: callers await while holding it
  List<int> get queueKeys => List.of(_queue.keys);
  int get currentIndex => _queue.currentIndex;
  int get userAhead => _queue.userAhead;
  bool get currentFromUser => _queue.currentFromUser;
  bool get hasNext => _queue.hasNext || (_queueRadio != null && _queue.items.length > 1);
  bool get shuffleEnabled => _queue.shuffle;
  PlayRepeat get repeatMode => _queue.repeat;

  /// The list playback was started from, if any (a playlist, an album, the search
  /// results…): «Svuota» builds what follows again from it.
  List<QueueId>? get sourceIds => _ps.source == null ? null : List.unmodifiable([for (final i in _ps.source!) QueueId(i)]);

  Future<void> playQueue(List<QueueId> queue, int index) => _ctl.playQueue(queue, index);

  /// Plays [stations] from [index]; shuffle and repeat are set aside until something else plays.
  Future<void> playStations(List<RadioStation> stations, int index) => _radio.playStations(stations, index);

  /// What Android Auto and other media browsers see (set at start-up).
  MediaBrowseTree? browse;

  @override
  Future<List<MediaItem>> getChildren(String parentMediaId, [Map<String, dynamic>? options]) =>
      _session.getChildren(parentMediaId);

  @override
  Future<MediaItem?> getMediaItem(String mediaId) => _session.getMediaItem(mediaId);

  @override
  Future<List<MediaItem>> search(String query, [Map<String, dynamic>? extras]) => _session.search(query);

  @override
  Future<void> playFromMediaId(String mediaId, [Map<String, dynamic>? extras]) => _session.playFromMediaId(mediaId);

  /// Loads the queue paused, at [position] (used to resume after a restart).
  Future<void> restore(List<QueueId> ids, int index, Duration position, {int userAhead = 0, bool counted = false}) =>
      _restorer.restore([for (final q in ids) q.value], index, position, userAhead: userAhead).then((_) => _ps.playCounted |= counted);

  /// Where the listen being recorded came from (`PlayContextKind.index`).
  void setPlayContext(int? kind, String? name, [String? uuid]) => _listen.setContext(kind, name, uuid);

  /// Uuid of the playlist the context is (F-313), when it is one.
  String? get playContextUuid => _listen.contextUuid;

  /// The context of the list started last (null: none).
  ({int kind, String? name})? get playContext => _listen.context;

  /// [playContext] as a listenable, for the providers that follow it.
  ValueListenable<({int kind, String? name})?> get playContextListenable => _listen.contextListenable;

  /// The notification subtitle while a stream loads (the app sets the localized text).
  String Function() loadingLabel = () => 'Caricamento…';

  /// The notification buttons' labels; the app sets the current language here.
  MediaControlLabels Function() controlLabels = () => MediaControlLabels.defaults;

  /// Publishes again so the buttons show the labels of a language just chosen.
  void republishControls() {
    if (_disposed) return;
    if (_remote != null) return _link.reshow();
    if (currentTrack == null) return; // nothing loaded: no new idle publish
    _publish(playbackState.value.processingState);
  }

  /// The app language changed: buttons, the «loading» subtitle of the current item and the browse folders follow.
  void languageChanged(String code) {
    republishControls();
    if (!_disposed && currentTrack != null && _remote == null) mediaItem.add(_toMediaItem(currentTrack!));
    browse?.labels = BrowseLabels.forLanguage(code);
  }

  /// A stream (not a radio) waits for its file: the UI shows a spinner (R-02).
  bool get loadingStream => _ls.waitingStream && !isRadio;

  void _publish(AudioProcessingState processing) => _session.publish(processing);
  MediaItem _toMediaItem(Track t) => _session.toMediaItem(t);

  /// The current track changed: screens and the session show it.
  void _showTrack(Track t) {
    _trackController.add(t);
    mediaItem.add(_toMediaItem(t));
  }

  /// The start-up restore found no queue: a play() that waited for it is forgotten.
  void forgetPlayOnRestore() => _ls.playOnRestore = false;

  /// The headset and the notification's own button: «media» is one button that
  /// toggles (85, HEADSETHOOK, widget, tile); with a Jam it goes to the Jam.
  @override
  Future<void> click([MediaButton button = MediaButton.media]) {
    if (button != MediaButton.media || _remote != null) return super.click(button);
    return _queue.currentId == null ? play() : togglePlayPause();
  }

  Future<void> togglePlayPause() => _ctl.togglePlayPause();
  @override
  Future<void> play() => _ctl.play();
  @override
  Future<void> pause() => _ctl.pause();
  @override
  Future<void> stop() => _ctl.stop();
  @override
  Future<void> seek(Duration position) => _ctl.seek(position);
  @override
  Future<void> skipToNext() => _ctl.skipToNext();
  @override
  Future<void> skipToPrevious() => _ctl.skipToPrevious();
  @override
  Future<void> skipToQueueItem(int index) => _ctl.skipToQueueItem(index);
  Future<void> skipToQueueItemFull(int index) => _ctl.skipToQueueItemFull(index); // «Ascolta intero»
  Future<void> removeFromQueue(int index) => _edit.removeFromQueue(index);
  Future<void> removeTracks(Set<int> ids) => _edit.removeTracks(ids);
  int insertAt(int index, QueueId id) => _edit.insertAt(index, id);
  bool replaceQueueId(QueueId old, QueueId replacement) => _edit.replaceQueueId(old, replacement);
  Future<void> removeQueueId(QueueId id) => _edit.removeQueueId(id);
  void moveInQueue(int from, int to) => _edit.moveInQueue(from, to);

  /// «Svuota»: everything after the current track is dropped (D-865).
  /// Returns the queue as it was, for an undo; null with nothing playing.
  QueueState? clearUpcoming() => _edit.clearUpcoming();

  /// Undoes [clearUpcoming] while the same track still plays.
  void restoreQueue(QueueState state) => _edit.restoreQueue(state);

  /// Undo of a queue removal: see [PlayQueue.putBack].
  void putBackInQueue(int index, QueueId id, {required bool user}) => _edit.putBackInQueue(index, id, user: user);
  void addToQueue(QueueId id) => _edit.addToQueue(id);

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) => _ctl.setShuffleMode(shuffleMode);

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) => _ctl.setRepeatMode(repeatMode);

  void setShuffleAndRepeat({required bool shuffle, required PlayRepeat repeat}) =>
      _ctl.setShuffleAndRepeat(shuffle: shuffle, repeat: repeat);

  /// Hands the system controls to [transport] (a Jam) until it is detached
  /// with null. The local queue and backend are not touched meanwhile.
  void attachRemote(RemoteTransport? transport) => _link.attach(transport);

  /// A Jam starting stops the radio, like it stops local music.
  void _stopRadioForJam() {
    _radio.resetForJam();
    _ls.token++;
    unawaited(_backend.stop());
    _ps.current = null;
    _trackController.add(null);
  }

  /// The user marked the episode [trackId] as heard by hand (see [EpisodeBookmarks.heardByHand]).
  void episodeHeardByHand(int trackId) => _bookmarks.heardByHand(trackId);

  /// The user took the heard mark off [trackId].
  void episodeUnheardByHand(int trackId) => _bookmarks.unheardByHand(trackId);

  Future<void> dispose() async {
    _disposed = true;
    _session.cancelIdleTimer(); _ls.playPending = false;
    _radio.cancelTimers();
    _listen.end();
    await _link.cancel();
    preparer = null;
    for (final s in _subs) {
      await s.cancel();
    }
    await _ev.positionOut.close();
    await _ev.durationOut.close();
    await _trackController.close();
    await _queueController.close();
    await _win.pausedAtTrackEnd.close();
    await _radio.close();
    await _backend.dispose();
  }
}
