import 'dart:async';

import '../../core/app_log.dart';
import '../../services/audio/audio_backend.dart';

/// How much of each end the editor plays (R-382).
const kTrimPreviewMs = 5000;

/// The editor's preview (R-382): its own [AudioBackend], never registered in audio_service, with no
/// listen tracker, history or queue. The main player is paused by [pauseMain] on the first preview and
/// handed back by [close] (only if it was playing); it keeps its track and position.
class TrimPreview {
  TrimPreview(this._factory, {required this.pauseMain, required this.resumeMain});

  final AudioBackend Function() _factory;

  /// Pauses the main player; returns whether it was playing.
  final Future<bool> Function() pauseMain;
  final Future<void> Function() resumeMain;

  AudioBackend? _backend;
  bool _mainWasPlaying = false, _paused = false, _closed = false;
  int _gen = 0; // a newer play() or stop() supersedes older ones

  /// Plays [startMs]..[endMs] of [path] from the beginning of that part.
  Future<void> play(String path, int startMs, int endMs) async {
    if (_closed) return;
    final gen = ++_gen;
    if (!_paused) {
      _paused = true;
      _mainWasPlaying = await pauseMain();
      // Closed while the pause was in flight: close() saw no playing main yet, so the hand-back is ours.
      if (_closed) return _resume();
    }
    await _drop();
    if (_closed || gen != _gen) return;
    final b = _backend = _factory();
    try {
      await b.setVolume(1);
      await b.load(path, clip: Clip(startMs: startMs, endMs: endMs));
      if (_backend == b) await b.play();
    } on Object catch (e, st) {
      // A newer preview cut this load: expected, not a failure.
      if (e is BackendException && e.interrupted) {
        AppLog.d('trim preview: load superseded');
      } else {
        AppLog.w('trim preview failed', e, st);
      }
    }
  }

  /// Stops the clip, keeping the main player paused (app sent to the background).
  Future<void> stop() {
    _gen++;
    return _drop();
  }

  Future<void> _resume() async {
    if (!_mainWasPlaying) return;
    _mainWasPlaying = false;
    try {
      await resumeMain();
    } on Object catch (e, st) {
      AppLog.w('trim preview: resuming the main player failed', e, st);
    }
  }

  Future<void> _drop() async {
    final b = _backend;
    _backend = null;
    if (b == null) return;
    try {
      await b.stop();
      await b.dispose();
    } on Object catch (e, st) {
      AppLog.w('trim preview cleanup failed', e, st);
    }
  }

  /// Closes the preview player and gives the main one back.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _drop();
    await _resume();
  }
}
