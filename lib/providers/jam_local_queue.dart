import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/repositories/track_trim.dart' show playedDurationMs;
import '../data/settings/settings_store.dart' show SavedPlayback;
import '../services/audio/codecore_audio_handler.dart';
import '../services/audio/playback_persistence.dart';
import '../services/audio/resume_point.dart' show isPastEnd;
import 'player_streams.dart' show audioHandlerProvider, playbackPersistenceProvider;
import 'settings_providers.dart';
import '../services/jam/jam_part_feeder.dart' show jamPartKeys;
import 'shuffle_plus_providers.dart' show ShuffleMode;
import '../core/audio/queue_id.dart';

/// A guest's own queue from before the Jam (R-90), kept in memory and aside on disk,
/// and put back when the Jam is left. A host keeps its queue: only the shuffle mode.
class JamLocalQueue {
  JamLocalQueue(this._ref, this._unplayed, {this.hostPlayed, this.countedRow});

  /// The row whose listen the Jam left counted: resuming it is the same listen.
  final int? Function()? countedRow;

  /// A getter, not the Ref: a rebuilt provider gets a new Ref and the first goes unmounted.
  final Ref Function() _ref;

  /// Our part of «Coda insieme» not yet played (the Jam's `_part.unplayed`).
  final List<int> Function() _unplayed;

  /// What a host's Jam played of its own seed (see `JamPart.hostPlayed`); null: nothing is carried over.
  final ({Set<String> keys, Set<String> entered, String? partial, Duration position}) Function()? hostPlayed;

  /// A host's queue from before the Jam: [at] is the local index of each seed track, in seed order.
  ({List<int> ids, int index, int ahead, List<int> seed, List<int> at})? _host;

  /// The guest's own queue from before the Jam (R-90); null for a host.
  ({List<int> ids, int index, Duration position})? saved;
  PlaybackPersistence? _persistence;
  CodecoreAudioHandler? _localHandler;
  ShuffleMode? _mode;

  /// The part last written aside: a new write only when it changes.
  List<int> _asidePart = const [];

  /// Keeps the local queue, track and position on disk and in memory.
  Future<void> save() async {
    final handler = _ref().read(audioHandlerProvider);
    _localHandler = handler;
    _mode = _shuffleMode(handler);
    // The live position: a paused player emits none, so the stream can be 0.
    var position = handler.playbackState.value.position;
    // audio_service extrapolates a playing position: past the end of the played part (the player's
    // timeline is the part's, R-390) it is stale.
    // «Ascolta intero» reports the file's time: the part's own is what the length is compared with.
    final t = handler.currentTrack;
    if (isPastEnd(position - handler.wholePlayShift, t == null ? 0 : playedDurationMs(t))) position = Duration.zero;
    saved = (
      ids: [for (final q in handler.queueIds) q.value],
      index: handler.currentIndex < 0 ? 0 : handler.currentIndex,
      position: position,
    );
    await (_persistence = _ref().read(playbackPersistenceProvider))
        ?.hold(position);
    await _keepAside();
  }

  /// A host keeps its queue on disk and in the player; the shuffle mode is put back (the Jam's player
  /// state drops «+»), and the queue is moved past its own tracks the Jam played (see [restore]).
  /// [seed]: the library ids that went into the Jam, in the order [jamSeedTracks] gave them.
  Future<void> saveMode([List<int> seed = const []]) async {
    _localHandler = _ref().read(audioHandlerProvider);
    _host = _hostSnapshot(_localHandler!, seed);
    _mode = _shuffleMode(_localHandler!);
    _persistence = _ref().read(playbackPersistenceProvider);
    await _keepAside();
  }

  /// The seed is the queue from the current track, wrapping, minus online and missing entries:
  /// walk it the same way to find where each seed track sits. No match: null (the queue stays).
  ({List<int> ids, int index, int ahead, List<int> seed, List<int> at})? _hostSnapshot(CodecoreAudioHandler h, List<int> seed) {
    final ids = [for (final q in h.queueIds) q.value];
    final cur = h.currentIndex < 0 || h.currentIndex >= ids.length ? 0 : h.currentIndex;
    final at = <int>[];
    for (var n = 0; n < ids.length; n++) {
      final i = (cur + n) % ids.length;
      if (at.length < seed.length && ids[i] == seed[at.length]) at.add(i);
    }
    if (at.length != seed.length) return null;
    return (ids: ids, index: cur, ahead: h.userAhead, seed: seed, at: at);
  }

  /// The Jam's part changed: write it aside again, only when it differs from the last write.
  void refreshAside() {
    if (saved == null) return;
    if (!listEquals(_unplayed(), _asidePart)) unawaited(_keepAside());
  }

  ShuffleMode _shuffleMode(CodecoreAudioHandler h) => !h.shuffleEnabled
      ? ShuffleMode.off
      : _ref().read(settingsProvider).shufflePlus
          ? ShuffleMode.plus
          : ShuffleMode.shuffle;

  /// What leaving gives back: our part not yet played, from its first track (D-209),
  /// else the queue as it was; null for a host.
  ({List<int> ids, int index, Duration position})? get _toGive {
    final s = saved;
    if (s == null) return null;
    final part = _unplayed();
    return part.isEmpty ? s : (ids: part, index: 0, position: Duration.zero);
  }

  /// The same, on disk, for an app closed in the middle of the Jam (D-341).
  Future<void> _keepAside() async {
    final mode = _mode;
    if (mode == null) return;
    final give = _toGive;
    _asidePart = _unplayed();
    final q = give == null ? (ids: const <int>[], index: 0, userAhead: 0) : savedQueue(give.ids, give.index);
    await _persistence?.keepAside(
      SavedPlayback(
        queueIds: q.ids,
        index: q.index,
        positionMs: give?.position.inMilliseconds ?? 0,
        shuffle: mode != ShuffleMode.off,
      ),
      plus: mode == ShuffleMode.plus,
    );
  }

  /// Puts the queue back as it was, paused, and lets the disk follow again.
  /// A Jam left in «Coda insieme» gives back our part not yet played, from its first
  /// track (D-209); never an empty queue when there was one before (invariant 6).
  /// The shuffle mode comes back as it was (D-342).
  Future<void> restore() async {
    final mode = _mode;
    _mode = null;
    _asidePart = const [];
    if (mode == null) return;
    final give = _toGive;
    saved = null;
    final handler = _localHandler;
    final persistence = _persistence;
    _persistence = null;
    if (handler != null) {
      handler.setShuffleAndRepeat(shuffle: mode != ShuffleMode.off, repeat: handler.repeatMode);
      final plus = mode == ShuffleMode.plus;
      if (_ref().read(settingsProvider).shufflePlus != plus) {
        _ref().read(settingsProvider.notifier).update((c) => c.copyWith(shufflePlus: plus));
      }
    }
    if (give == null) await _giveHost(handler, persistence);
    if (give != null) {
      try {
        await handler?.restore([for (final i in give.ids) QueueId(i)], give.index, give.position);
      } on Object catch (e, st) {
        AppLog.w('jam: could not restore the local queue', e, st);
      }
      persistence?.release(give.position);
      await persistence?.flush();
    }
    await persistence?.dropAside();
  }

  /// A host's own tracks the Jam played count as listened: the queue goes on at the first one not
  /// played, paused (the played ones stay before it). The Jam's current track resumes at its Jam
  /// position, or from its start when that was never played. Every doubt leaves the queue as it was.
  Future<void> _giveHost(CodecoreAudioHandler? handler, PlaybackPersistence? persistence) async {
    final h = _host, played = hostPlayed?.call();
    _host = null;
    if (h == null || played == null || handler == null || h.seed.isEmpty) return;
    final keys = jamPartKeys(h.seed);
    // The first track the Jam took and did not play; seed tracks it never accepted do not count.
    final j = keys.indexWhere((k) => played.entered.contains(k) && !played.keys.contains(k));
    var index = h.ids.length - 1; // all played: the state of a queue that reached its end
    var position = Duration.zero;
    if (j >= 0) {
      index = h.at[j];
      if (played.partial == keys[j] && played.position > Duration.zero) {
        position = played.position;
      } else {
        // Streamed entries before it (never in the Jam) were not skipped by it.
        while (index > 0 && h.ids[index - 1] < 0) {
          index--;
        }
      }
    }
    if (played.keys.isEmpty && position == Duration.zero) return; // nothing played
    // The «play next» block: what is still right after the new current.
    final ahead = index < h.index ? 0 : (h.index + h.ahead - index).clamp(0, h.ahead);
    try {
      if (!listEquals([for (final q in handler.queueIds) q.value], h.ids)) return; // changed meanwhile
      final counted = position > Duration.zero && h.ids[index] == countedRow?.call();
      await handler.restore([for (final i in h.ids) QueueId(i)], index, position, userAhead: ahead, counted: counted);
      await persistence?.flush();
    } on Object catch (e, st) {
      AppLog.w('jam: could not move the host queue past the played tracks', e, st);
    }
  }
}
