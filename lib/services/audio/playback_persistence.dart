import 'dart:async';

import '../../core/app_log.dart';
import '../../core/pending_writes.dart';
import '../../data/settings/settings_store.dart';
import 'codecore_audio_handler.dart';
import '../../data/repositories/track_kinds.dart';

/// The queue as saved: online entries do not survive a restart, so they are
/// dropped. [index] points to the current library track, or, when the current
/// one is online, to the library track that followed it. [userAhead] is the
/// block length after the current entry; it comes back without the online
/// entries, and without the online current (the restored current is the first
/// library entry after it, which the count included).
({List<int> ids, int index, int userAhead}) savedQueue(
  List<int> ids,
  int index, {
  int userAhead = 0,
}) {
  final kept = [
    for (final id in ids)
      if (!isOnlineId(id)) id,
  ];
  if (kept.isEmpty) return (ids: kept, index: 0, userAhead: 0);
  var at = 0;
  for (var i = 0; i < ids.length && i < index; i++) {
    if (!isOnlineId(ids[i])) at++;
  }
  var ahead = ids
      .skip(index + 1)
      .take(userAhead)
      .where((id) => !isOnlineId(id))
      .length;
  if (ahead > 0 && index < ids.length && isOnlineId(ids[index])) ahead--;
  return (ids: kept, index: at.clamp(0, kept.length - 1), userAhead: ahead);
}

/// Debounced (2 s) save of queue/position/volume so playback can resume.
class PlaybackPersistence {
  PlaybackPersistence(this._handler, this._store);

  final CodecoreAudioHandler _handler;
  final SettingsStore _store;
  final List<StreamSubscription<Object?>> _subs = [];
  Timer? _timer;
  double _volume = 1.0;
  Duration _position = Duration.zero;
  bool _held = false;

  /// The list key to save with the queue (only the Home's lock has one), read
  /// at every save so a queue that replaced it clears it.
  String? Function()? listKey;

  /// Restores the saved queue paused at the saved position. A copy kept aside
  /// by a Jam left open (D-341) comes back instead: its Shuffle+ flag goes to
  /// [applyPlus], and the copy is deleted only once all that is done (or failed:
  /// no loop on a bad copy).
  Future<void> restore({
    void Function(bool plus)? applyPlus,
    void Function(String listKey, List<int> ids)? applyListKey,
  }) async {
    final s = _store.readPlayback();
    ({SavedPlayback queue, bool plus})? aside;
    try {
      aside = _store.readJamAside();
    } on Object catch (e, st) {
      AppLog.w('jam: unreadable queue kept aside', e, st);
    }
    try {
      _volume = s.volume;
      await _handler.setVolume(s.volume);
      // A copy with no queue (a host) carries only the shuffle mode.
      final q = aside != null && aside.queue.queueIds.isNotEmpty ? aside.queue : s;
      _handler.setShuffleAndRepeat(shuffle: aside?.queue.shuffle ?? s.shuffle, repeat: s.repeat);
      if (q.queueIds.isNotEmpty) {
        // The copy kept aside is the queue from before the Jam: same context as [s].
        _handler.setPlayContext(s.contextKind, s.contextName);
        _position = Duration(milliseconds: q.positionMs); // start() may already run: a flush finds the restored place
        await _handler.restore(q.queueIds, q.index, Duration(milliseconds: q.positionMs),
            userAhead: q.userAhead);
        final key = s.listKey;
        if (key != null) applyListKey?.call(key, q.queueIds);
        if (aside != null) {
          await flush(); // the disk follows the queue now back
        }
      }
      if (aside != null) applyPlus?.call(aside.plus);
    } finally {
      _handler.forgetPlayOnRestore();
      await dropAside();
    }
  }

  /// Keeps [q] aside for a restart in the middle of a Jam (D-341).
  Future<void> keepAside(SavedPlayback q, {required bool plus}) async {
    try {
      await _store.writeJamAside(q, plus: plus);
    } on Object catch (e, st) {
      AppLog.w('jam: could not keep the queue aside', e, st);
    }
  }

  Future<void> dropAside() async {
    try {
      await _store.clearJamAside();
    } on Object catch (e, st) {
      AppLog.w('jam: could not drop the queue kept aside', e, st);
    }
  }

  void start() {
    _subs
      ..add(_handler.positionStream.listen((p) {
        _position = p;
        _schedule();
      }))
      ..add(_handler.queueChanges.listen((_) => _schedule()))
      ..add(_handler.currentTrackStream.listen((_) => _schedule()))
      // A pause is saved now: a forced exit after it must find the position (F-1303).
      ..add(_handler.playbackState
          .map((s) => s.playing)
          .distinct()
          .skip(1)
          .where((playing) => !playing)
          .listen((_) => flush().ignore())); // flush logs its own failures
  }

  void setVolume(double v) {
    _volume = v;
    _schedule();
  }

  void _schedule() {
    _timer ??= Timer(const Duration(seconds: 2), () {
      _timer = null;
      PendingWrites.track(flush());
    });
  }

  /// Saves now, then keeps the disk as it is until [release]: a Jam guest's
  /// queue from before the Jam is what a restart in the middle of it finds.
  Future<void> hold(Duration position) async {
    _position = position;
    final f = flush(); // reads _held synchronously: a release meanwhile stays
    _held = true;
    await f;
  }

  /// The disk follows again, from [position] (where the restored track waits).
  void release(Duration position) {
    _position = position;
    _held = false;
  }

  Future<void> flush() async {
    if (_held) return;
    try {
      final ids = _handler.queueIds, cur = _handler.currentIndex < 0 ? 0 : _handler.currentIndex;
      final q = savedQueue(ids, cur, userAhead: _handler.userAhead);
      // Only online/radio entries: the last real queue stays on disk (F-1301), but volume, shuffle and repeat
      // are still saved. An EMPTY queue is saved as it is.
      if (ids.isNotEmpty && q.ids.isEmpty) {
        final old = _store.readPlayback();
        await _store.writePlayback(SavedPlayback(
          queueIds: old.queueIds,
          index: old.index,
          positionMs: old.positionMs,
          volume: _volume,
          shuffle: _handler.shuffleEnabled,
          repeat: _handler.repeatMode,
          contextKind: old.contextKind,
          contextName: old.contextName,
          listKey: old.listKey,
          userAhead: old.userAhead,
        ));
        return;
      }
      // The position of an online current is not the library track's that the index then points to (F-1300).
      final onlineCurrent = cur < ids.length && isOnlineId(ids[cur]);
      await _store.writePlayback(SavedPlayback(
        queueIds: q.ids,
        index: q.index,
        positionMs: onlineCurrent ? 0 : _position.inMilliseconds,
        volume: _volume,
        shuffle: _handler.shuffleEnabled,
        repeat: _handler.repeatMode,
        contextKind: _handler.playContext?.kind,
        contextName: _handler.playContext?.name,
        listKey: listKey?.call(),
        userAhead: q.userAhead,
      ));
    } on Object catch (e, st) {
      AppLog.w('persist playback failed', e, st);
    }
  }

  Future<void> dispose() async {
    _timer?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
  }
}
