import 'dart:async';

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/play_history_repository.dart';
import '../../data/repositories/track_kinds.dart';
import '../../data/play_context_kind.dart';
import '../audio/audio_backend.dart';
import '../audio/listen_tracker.dart';
import 'jam_models.dart';

/// What this phone plays in a Jam counts as a listen (F-1556): after half the track or
/// 30 s of real playback, once each time the track starts.
class JamListenRecorder {
  JamListenRecorder({
    required this.deviceId,
    required AudioBackend backend,
    required this.loadedItemId,
    required this.row,
    required this.history,
    required this.registerPlay,
    required this.recordHistory,
    required this.now,
  }) {
    _subs
      ..add(backend.position.listen(_onPosition))
      ..add(backend.state.listen(_onBackend, onError: (Object e, StackTrace st) => AppLog.w('jam listen: player error', e, st)));
  }

  final String deviceId;

  /// The item the backend has loaded: positions of any other one are not this listen's.
  final int? Function() loadedItemId;

  /// The local row the listen of an item counts on; null: it has none.
  final Future<Track?> Function(JamItem item) row;
  final PlayHistoryRepository Function() history;
  final Future<void> Function(int trackId) registerPlay;
  final bool Function() recordHistory;
  final DateTime Function() now;

  final _subs = <StreamSubscription<Object?>>[];
  ListenTracker? _tracker;
  JamItem? _item;
  int _at = 0; // positionAt of the last state

  /// The row whose current listen already counted (set when the Jam goes on with a local one).
  int? heard;
  var _mine = false;
  var _playing = false;
  var _counted = false;
  var _last = Duration.zero;
  var _turn = 0; // bumps when a listen closes: a late row lookup must not reopen it

  /// The Jam's state changed: another item, or this phone no longer playing, closes the listen.
  void update(JamState s) {
    final mine = !s.ended && s.outputs.contains(deviceId);
    if (s.current?.id != _item?.id) {
      _close();
      _counted = false;
      if (_item != null) heard = null;
    } else if (_mine && !mine) {
      _hold();
    } else if (!mine && s.positionMs == 0 && s.positionAt != _at) {
      _restart(); // a new round went by while this phone was not playing
    }
    _item = s.current;
    _mine = mine;
    _at = s.positionAt;
  }

  /// Not playing here any more: the time so far is saved, the listen waits for a return.
  void _hold() {
    _last = Duration.zero;
    _tracker
      ?..flush()
      ..enterTrack(keepListen: true);
  }

  void _close() {
    _turn++;
    _last = Duration.zero;
    _tracker?.end();
  }

  void _restart() {
    _close();
    _counted = false;
    heard = null;
  }

  void _onBackend(BackendState s) {
    _playing = s == BackendState.playing;
    if (s == BackendState.completed) _restart();
  }

  void _onPosition(Duration p) {
    final item = _item;
    if (item == null || !_mine || loadedItemId() != item.id) return;
    final length = item.durationMs;
    // A new round this phone did not complete itself (another output ended it first).
    // It must jump back: under 6 s every position is near both ends.
    if (length > 0 && p < _last && _last.inMilliseconds >= length - 3000 && p.inMilliseconds < 3000) {
      _restart();
    }
    _last = p;
    final tracker = _tracker ??= ListenTracker(
      history: history(),
      recordHistory: recordHistory,
      isPlaying: () => _playing,
      speed: () => 1, // the sync follower's nudges are too small to matter
      now: now,
    )..setContext(PlayContextKind.jam.index, null);
    tracker
      ..tick(p)
      ..flushIfDue();
    if (_counted || !_playing) return;
    final ms = tracker.playedMs;
    if (ms < 30000 && !(length > 0 && ms * 2 >= length)) return;
    _counted = true;
    _count(item, _turn); // catches its own errors
  }

  Future<void> _count(JamItem item, int turn) async {
    if (!recordHistory()) return;
    try {
      final track = await row(item);
      // Closed while looked up: neither the play count nor the history row.
      if (turn != _turn || track == null || !listenKinds.contains(track.kind)) return;
      if (track.id == heard) return; // counted by the local player already
      heard = track.id;
      _tracker?.begin(track, track.id);
      await registerPlay(track.id);
    } on Object catch (e, st) {
      AppLog.w('jam: could not record the listen', e, st);
    }
  }

  Future<void> dispose() async {
    _close();
    for (final s in _subs) {
      await s.cancel();
    }
  }
}
