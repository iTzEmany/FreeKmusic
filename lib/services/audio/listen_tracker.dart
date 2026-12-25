import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/play_history_repository.dart';
import '../../data/repositories/track_kinds.dart';

/// Times the listen being recorded: the time really spent playing the current
/// track, its row in the history and the context it came from. Knows nothing
/// of the handler: it gets what it needs through the constructor.
class ListenTracker {
  ListenTracker({
    required this.history,
    required this.recordHistory,
    required this.isPlaying,
    required this.speed,
    required this.now,
  });

  final PlayHistoryRepository? history;

  /// The history is written only while this is on.
  final bool Function() recordHistory;
  final bool Function() isPlaying;
  final double Function() speed;
  final DateTime Function() now;

  final _context = ValueNotifier<({int kind, String? name})?>(null);

  // The row (once it counted as played), the time spent playing the current
  // track and the last position seen.
  Future<int?>? _row;
  int _playedMs = 0;
  int _flushedMs = 0;
  Duration? _lastTick;

  /// Time really played of the current track so far.
  int get playedMs => _playedMs;

  /// Uuid of the playlist the context is (F-313), when it is one.
  String? contextUuid;

  /// The context of the list started last (null: none); the one source, so a
  /// new controller still resumes the queue with its name (D-364).
  ({int kind, String? name})? get context => _context.value;

  ValueListenable<({int kind, String? name})?> get contextListenable =>
      _context;

  /// Where the listen being recorded came from (`PlayContextKind.index`).
  void setContext(int? kind, String? name, [String? uuid]) {
    // shortcut: the uuid is not saved with the queue; after a restart plays carry the name only.
    contextUuid = kind == null ? null : uuid;
    _context.value = kind == null ? null : (kind: kind, name: name);
  }

  /// Time really spent playing the current track: the position moving on while
  /// playing (a seek is a jump, not time; at 2× it is half the music).
  void tick(Duration p) {
    final prev = _lastTick;
    _lastTick = p;
    if (prev == null || !isPlaying()) return;
    final d = p - prev;
    if (d > Duration.zero && d < const Duration(seconds: 3)) {
      _playedMs += (d.inMilliseconds / speed()).round();
    }
  }

  /// Writes the time played so far when 30 s have gone unsaved.
  void flushIfDue() {
    if (_row != null && _playedMs - _flushedMs >= 30000) flush();
  }

  /// The track just counted as played: opens its row in the history.
  void begin(Track track, int listenId) {
    final repo = history;
    // Podcast episodes are not music: they stay out of the history and the recap.
    if (repo == null || !recordHistory() || !listenKinds.contains(track.kind)) {
      return;
    }
    _flushedMs = _playedMs;
    _row = repo
        .start(
          listenId,
          now().millisecondsSinceEpoch,
          context: _context.value?.kind,
          contextName: _context.value?.name,
          contextUuid: contextUuid,
          msPlayed: _playedMs,
        )
        .then<int?>((id) => id)
        .catchError((Object e, StackTrace st) {
          AppLog.w('could not record the listen', e, st);
          return null;
        });
  }

  /// Writes the time played so far into the row (it only grows).
  void flush() {
    final row = _row;
    if (row == null || _playedMs == _flushedMs) return;
    final ms = _playedMs;
    _flushedMs = ms;
    unawaited(
      row
          .then((id) async {
            if (id != null) await history!.finish(id, ms);
          })
          .catchError((Object e, StackTrace st) {
            AppLog.w('could not update the listen', e, st);
          }),
    );
  }

  void end() {
    flush();
    _row = null;
    _playedMs = 0;
    _flushedMs = 0;
    _lastTick = null;
  }

  /// A new track is current: the position seen is no longer the last one, and
  /// unless the listen goes on ([keepListen]) the time counters start again.
  void enterTrack({required bool keepListen}) {
    _lastTick = null;
    if (!keepListen) {
      _playedMs = 0;
      _flushedMs = 0;
    }
  }
}
