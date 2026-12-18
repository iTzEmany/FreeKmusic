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

  /// Plays [startMs]..[endMs] of [path] from the beginning of that part.
  Future<void> play(String path, int startMs, int endMs) async {
    if (_closed) return;
    if (!_paused) {
      _paused = true;
      _mainWasPlaying = await pauseMain();
    }
    await _drop();
    if (_closed) return;
    final b = _backend = _factory();
    try {
      await b.setVolume(1);
      await b.load(path, clip: Clip(startMs: startMs, endMs: endMs));
      if (_backend == b) await b.play();
    } on BackendException catch (e) {
      AppLog.w('trim preview failed: ${e.message}');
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
    if (_mainWasPlaying) await resumeMain();
  }
}
