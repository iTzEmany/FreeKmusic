import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../../core/app_log.dart';
import '../../core/online/google_thumb.dart';
import '../../core/radio/radio_station.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart' show TrackQueueId, isEpisodeTrack;
import 'audio_backend.dart';
import 'media_browse_tree.dart';
import 'media_control_labels.dart';
import 'online_entries.dart';
import 'play_queue.dart';
import '../../core/audio/queue_id.dart';

/// What the system sees of the player: the media item, the playback state and
/// the Android Auto browse tree, plus the idle park (R-228). Knows nothing of
/// the handler: it gets what it needs through the constructor.
class MediaSessionPublisher {
  MediaSessionPublisher({
    required this.showItem,
    required this.showState,
    required this.lastState,
    required this.queue,
    required this.online,
    required this.browse,
    required this.coverPathFor,
    required this.loadingLabel,
    required this.controlLabels,
    required this.onAir,
    required this.current,
    required this.duration,
    required this.position,
    required this.speed,
    required this.backendState,
    required this.waitingStream,
    required this.wantsToPlay,
    required this.loadingStream,
    required this.isRadio,
    required this.hasRemote,
    required this.disposed,
    required this.saveBookmarks,
    required this.setPlayContext,
    required this.playQueue,
    required this.playStations,
    required this.stopServiceWhenIdle,
    required this.idleParkAfter,
  });

  final void Function(MediaItem? item) showItem;
  final void Function(PlaybackState state) showState;
  final PlaybackState Function() lastState;
  final PlayQueue queue;
  final OnlineEntries? Function() online;
  final MediaBrowseTree? Function() browse;
  final String? Function(Track t) coverPathFor;
  final String Function() loadingLabel;
  final MediaControlLabels Function() controlLabels;
  final String? Function() onAir;
  final Track? Function() current;
  final Duration? Function() duration;
  final Duration Function() position;
  final double Function() speed;
  final BackendState Function() backendState;
  final bool Function() waitingStream;
  /// The user wants to listen and a stream is still loading (247.10): the session stays `playing`.
  final bool Function() wantsToPlay;
  final bool Function() loadingStream;
  final bool Function() isRadio;
  final bool Function() hasRemote;
  final bool Function() disposed;
  final void Function() saveBookmarks;
  final void Function(int? kind, String? name) setPlayContext;
  final Future<void> Function(List<QueueId> ids, int index) playQueue;
  final Future<void> Function(List<RadioStation> stations, int index)
  playStations;
  final bool stopServiceWhenIdle;
  final Duration idleParkAfter;

  Timer? _idleTimer;
  bool _parked = false;
  bool _loadingStream = false;

  /// Another track or a Jam: the real state is shown, the wait starts again.
  void unpark() => _parked = false;

  void cancelIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  /// Back to a clean wait: no timer, not parked.
  void resetIdle() {
    cancelIdleTimer();
    _parked = false;
  }

  MediaItem toMediaItem(Track t) {
    final o = online();
    final radio = t.queueId.isOnline ? o?.radioOf(QueueId(t.id)) : null;
    if (radio != null) {
      final icon = radio.station.faviconUrl;
      final air = onAir();
      return MediaItem(
        id: 'radio:${radio.station.id}',
        title: air ?? radio.station.name,
        artist: air == null ? null : radio.station.name,
        artUri: icon.isEmpty ? null : Uri.tryParse(icon),
        extras: const {'online': true, 'radio': true},
      );
    }
    final entry = t.queueId.isOnline ? o?.entryOf(QueueId(t.id)) : null;
    if (entry != null) {
      final thumb = entry.result.thumbnailUrl;
      return MediaItem(
        id: 'online:${entry.result.id}',
        title: t.title,
        artist: loadingStream() ? loadingLabel() : t.artist,
        album: t.album,
        duration: duration(),
        artUri: thumb == null ? null : Uri.tryParse(googleThumbAt(thumb, 544)),
        extras: const {'online': true},
      );
    }
    final cover = coverPathFor(t);
    return MediaItem(
      id: '${t.id}',
      title: t.title,
      artist: loadingStream() ? loadingLabel() : t.artist,
      album: t.album,
      duration: duration(),
      artUri: cover == null ? null : Uri.file(cover),
    );
  }

  void publish(AudioProcessingState processing) {
    if (hasRemote()) return; // the Jam owns the notification
    final state = backendState();
    if (processing == AudioProcessingState.error && state != BackendState.error) processing = AudioProcessingState.idle; // a car error is not sticky
    final cur = current();
    final loadingNow = loadingStream();
    final loadingChanged = loadingNow != _loadingStream;
    _loadingStream = loadingNow;
    final playing = state == BackendState.playing || wantsToPlay();
    final live = isRadio();
    if (playing) _parked = false;
    if (stopServiceWhenIdle &&
        !playing &&
        cur != null &&
        !waitingStream() &&
        !_parked) {
      _idleTimer ??= Timer(idleParkAfter, _park);
    } else {
      cancelIdleTimer();
    }
    final c = controlLabels();
    final skips = isEpisodeTrack(cur);
    showState(
      PlaybackState(
        processingState: _parked ? AudioProcessingState.idle : processing,
        playing: playing,
        controls: [
          c.previous,
          if (skips) c.rewind,
          playing ? c.pause : c.play,
          if (skips) c.forward,
          c.next,
        ],
        // Android 13+ draws the two skips itself; below it the small notification shows them around pause.
        androidCompactActionIndices: skips ? const [1, 2, 3] : const [0, 1, 2],
        systemActions: live ? const {} : const {MediaAction.seek},
        updatePosition: position(),
        speed: live ? 1.0 : speed(),
        queueIndex: queue.currentIndex < 0 ? null : queue.currentIndex,
        shuffleMode: queue.shuffle
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
        repeatMode: switch (queue.repeat) {
          PlayRepeat.off => AudioServiceRepeatMode.none,
          PlayRepeat.all => AudioServiceRepeatMode.all,
          PlayRepeat.one => AudioServiceRepeatMode.one,
        },
      ),
    );
    if (loadingChanged && cur != null) showItem(toMediaItem(cur));
  }

  /// The app left the recents (D-1150): the same park, at once.
  void park() {
    cancelIdleTimer();
    _park();
  }

  /// Paused for long: `idle` makes audio_service stop the service and drop the
  /// notification, while queue, track and place stay (R-228). Play wakes it up.
  void _park() {
    _idleTimer = null;
    if (disposed() || hasRemote() || backendState() == BackendState.playing) return;
    saveBookmarks();
    _parked = true;
    publish(AudioProcessingState.idle);
  }

  Future<List<MediaItem>> getChildren(String parentMediaId) async {
    try {
      return await browse()?.children(parentMediaId) ?? const [];
    } on Object catch (e, st) {
      AppLog.w('browse $parentMediaId failed', e, st);
      return const [];
    }
  }

  Future<MediaItem?> getMediaItem(String mediaId) async {
    try {
      return await browse()?.item(mediaId);
    } on Object catch (e, st) {
      AppLog.w('browse item $mediaId failed', e, st);
      return null;
    }
  }

  Future<List<MediaItem>> search(String query) async {
    try {
      return await browse()?.search(query) ?? const [];
    } on Object catch (e, st) {
      AppLog.w('browse search failed', e, st);
      return const [];
    }
  }

  Future<void> playFromMediaId(String mediaId) async {
    try {
      // A list of the car's menu is not the last one of the app; an id that
      // resolves to nothing leaves the context alone.
      final radio = await browse()?.resolveRadio(mediaId);
      if (radio != null) {
        setPlayContext(null, null);
        await playStations(radio.stations, radio.index);
        return;
      }
      final r = await browse()?.resolve(mediaId);
      if (r != null) {
        setPlayContext(null, null);
        await playQueue([for (final i in r.ids) QueueId(i)], r.index);
      }
    } on Object catch (e, st) {
      AppLog.w('play from $mediaId failed', e, st);
      if (!hasRemote() && backendState() != BackendState.playing) { showState(lastState().copyWith( // the car shows an error only when idle
          processingState: AudioProcessingState.error, errorCode: 0, errorMessage: 'play from $mediaId failed')); }
    }
  }
}
