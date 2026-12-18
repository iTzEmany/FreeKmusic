import 'dart:async';

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart';
import 'resume_point.dart';

/// Where the current track is (the bookmark of long tracks and of podcast
/// episodes) and what is told about episodes heard or resumed. Knows nothing of
/// the handler: it gets what it needs through the constructor.
class EpisodeBookmarks {
  EpisodeBookmarks({
    required this.current,
    required this.position,
    required this.seeking,
    required this.lengthOf,
    required this.setResumePosition,
    this.onEpisodeHeard,
    this.onEpisodeResumed,
    this.offset = _noOffset,
  });

  static int _noOffset() => 0;

  final Track? Function() current;
  final Duration Function() position;

  /// A seek has not landed yet: the position is not a place to keep.
  final bool Function() seeking;
  final int Function(Track) lengthOf;

  /// Where [position] starts in the file (a trim's start): the place is judged on the played part, stored in the file's timeline.
  final int Function() offset;
  final Future<void> Function(int id, int? ms) setResumePosition;
  final FutureOr<void> Function(int trackId)? onEpisodeHeard;
  final FutureOr<void> Function(int trackId)? onEpisodeResumed;

  /// The track whose place is not saved: its load or stream failed (it keeps its old
  /// bookmark) or the user took its place away.
  int? noSaveId;

  final _heard = <int>{};
  final _resumed = <int>{};

  /// Last bookmark written per track in this session (avoids repeat writes).
  final _saved = <int, int?>{};

  /// Stores where the current track is (only if it is long enough to matter).
  void save() {
    final t = current();
    if (t == null || isStreamTrack(t) || t.id == noSaveId || seeking()) {
      return;
    }
    final length = lengthOf(t);
    final episode = t.kind == kEpisodeKind;
    if (episode && episodeHeard(position(), length)) _markHeard(t);
    final point = resumePointFor(position(), length, episode: episode);
    final ms = point == null ? null : point + offset();
    if (episode && ms != null) _markResumed(t);
    if (ms == null && t.resumePositionMs == null && _saved[t.id] == null) {
      return;
    }
    if (_saved.containsKey(t.id) && _saved[t.id] == ms) return;
    _write(t, ms).ignore(); // _write logs its own failure
  }

  /// A track played to its end has no place to come back to.
  void forgetOfFinished() {
    final finished = current();
    if (finished == null || isStreamTrack(finished)) return;
    if (finished.kind == kEpisodeKind) _markHeard(finished);
    if (finished.resumePositionMs != null || _saved[finished.id] != null) {
      _write(finished, null).ignore();
    }
  }

  /// The user marked the episode [trackId] as heard by hand: its place is forgotten, and not
  /// written again while this listen goes on (it would put the episode back in «Riprendi»).
  void heardByHand(int trackId) {
    _saved[trackId] = null;
    _heard.add(trackId);
    _resumed.remove(trackId);
    if (current()?.id == trackId) noSaveId = trackId;
    unawaited(
      setResumePosition(trackId, null).catchError((Object e, StackTrace st) {
        AppLog.w('could not forget the place of episode $trackId', e, st);
      }),
    );
  }

  /// The user took the heard mark off [trackId]: this listen saves its place and ends as heard again.
  void unheardByHand(int trackId) {
    _heard.remove(trackId);
    if (noSaveId == trackId) noSaveId = null;
  }

  void _markResumed(Track episode) {
    if (!_resumed.add(episode.id)) return;
    _heard.remove(episode.id);
    _tell(onEpisodeResumed, episode, 'take the heard mark off');
  }

  void _markHeard(Track episode) {
    if (!_heard.add(episode.id)) return;
    _resumed.remove(episode.id);
    _tell(onEpisodeHeard, episode, 'mark as heard');
  }

  /// Calls [callback]; a failure, also an asynchronous one, is logged and never reaches playback.
  void _tell(
    FutureOr<void> Function(int)? callback,
    Track episode,
    String what,
  ) {
    if (callback == null) return;
    unawaited(
      Future<void>.sync(() => callback(episode.id)).catchError((
        Object e,
        StackTrace st,
      ) {
        AppLog.w('could not $what "${episode.title}"', e, st);
      }),
    );
  }

  Future<void> _write(Track t, int? ms) async {
    _saved[t.id] = ms;
    try {
      await setResumePosition(t.id, ms);
    } on Object catch (e, st) {
      AppLog.w('could not save the resume position of "${t.title}"', e, st);
    }
  }
}
