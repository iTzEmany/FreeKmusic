import 'dart:async';
import 'dart:io';

import '../../core/app_log.dart';
import '../../core/fire_and_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart';
import '../tags/fingerprinter.dart';
import 'spectrum_cache.dart';
import 'spectrum_codec.dart';

typedef SpectrumAnalyzer = Future<SpectrumData> Function(String path);

const _maxTrackMs = 30 * 60 * 1000;

/// Tracks that can have bars: a local file of music, of a format that decodes, up to 30 minutes.
bool spectrumSupports(Track t) =>
    !isStreamTrack(t) && listenKinds.contains(t.kind) && Fingerprinter.supports(t.path) && t.durationMs <= _maxTrackMs;

Future<SpectrumStamp?> _stampOfFile(String path) async {
  try {
    final stat = await File(path).stat();
    if (stat.type != FileSystemEntityType.file) return null;
    return (size: stat.size, mtimeMs: stat.modified.millisecondsSinceEpoch);
  } on FileSystemException catch (e, st) {
    AppLog.w('spectrum: file not read', e, st);
    return null;
  }
}

class _Job {
  _Job(this.id, this.path, this.stamp);

  final int id;
  final String path;
  final SpectrumStamp stamp;
  final done = Completer<SpectrumData?>();
}

/// Gives the analysis of a track from the cache, or makes it: one at a time, only in the foreground,
/// and only the last track asked for waits its turn.
class SpectrumService {
  SpectrumService({
    required this.analyze,
    required this.cache,
    required this.enabled,
    this._foreground = true,
    this.stampOf = _stampOfFile,
  });

  final SpectrumAnalyzer analyze;
  final SpectrumCache cache;
  final bool Function() enabled;

  /// Size and time of a file, null when it is not there; replaced by tests.
  final Future<SpectrumStamp?> Function(String path) stampOf;
  bool _foreground;

  _Job? _running, _waiting;
  int _asked = 0;
  final _failed = <int>{};

  /// Analyses the cache could not write (disk full, read-only): kept for this session.
  final _unsaved = <int, (SpectrumStamp, SpectrumData)>{};

  /// Null: switch off, unsupported track, failed, or another track was asked before this one started.
  Future<SpectrumData?> request(Track t) async {
    final turn = ++_asked;
    if (_waiting != null && _waiting!.id != t.id) stopWaiting();
    if (!enabled() || !spectrumSupports(t)) return null;
    final stamp = await stampOf(t.path);
    if (stamp == null) return null;
    final hit = await cache.get(t.id, stamp);
    // A newer request came while reading: this track no longer waits.
    if (hit != null || turn != _asked || !enabled()) return hit;
    if (_unsaved[t.id] case (final s, final data) when s == stamp) return data;
    for (final job in [_running, _waiting]) {
      if (job != null && job.id == t.id && job.stamp == stamp) return job.done.future;
    }
    if (_failed.contains(t.id)) return null;
    stopWaiting();
    final job = _waiting = _Job(t.id, t.path, stamp);
    _pump();
    return job.done.future;
  }

  /// The analysis of track [id] failed: it is not tried again in this session.
  bool hasFailed(int id) => _failed.contains(id);

  /// Drops the track that waits (switch off, or another one asked).
  void stopWaiting() {
    _waiting?.done.complete(null);
    _waiting = null;
  }

  void setForeground(bool value) {
    _foreground = value;
    _pump();
  }

  void _pump() {
    final job = _waiting;
    if (job == null || _running != null || !_foreground) return;
    if (!enabled()) return stopWaiting();
    _waiting = null;
    _running = job;
    fireAndLog(_run(job), 'spectrum');
  }

  Future<void> _run(_Job job) async {
    SpectrumData? out;
    try {
      final watch = Stopwatch()..start();
      final data = await analyze(job.path);
      final ms = watch.elapsedMilliseconds;
      if (data.frameCount == 0) throw StateError('no frames');
      // Switched off meanwhile: nothing is written.
      if (enabled()) {
        final bytes = await cache.put(job.id, job.stamp, data);
        if (bytes == 0) _unsaved[job.id] = (job.stamp, data);
        AppLog.i('spectrum: track ${job.id}, $ms ms, ${data.frameCount} frames, $bytes bytes');
        out = data;
      }
    } on Object catch (e, st) {
      _failed.add(job.id);
      AppLog.w('spectrum: track ${job.id} not analyzed', e, st);
    } finally {
      _running = null;
      job.done.complete(out);
      _pump();
    }
  }
}
