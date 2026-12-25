import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';

import '../../core/app_log.dart';
import 'audio_backend.dart';
import 'equalizer.dart';

/// Whether a failed stream load is worth one more address. ExoPlayer hides the
/// HTTP status of a refused address behind «(0) Source error» (the 403 is only
/// in logcat), so that message counts too; desktop (mpv) may name the status.
bool streamLooksExpired(Object e) {
  final text = '$e';
  return RegExp(r'\b(403|410)\b').hasMatch(text) ||
      (e is PlayerException && e.code == 0 && text.contains('Source error'));
}

class JustAudioBackend implements AudioBackend, GaplessCapable {
  /// [withEqualizer] (Android only) puts an `AndroidEqualizer` in the player's audio pipeline;
  /// the main player and the Jam's ask for it.
  factory JustAudioBackend({bool withEqualizer = false}) {
    if (withEqualizer && Platform.isAndroid) {
      final eq = AndroidEqualizer();
      return JustAudioBackend._(
        AudioPlayer(audioPipeline: AudioPipeline(androidAudioEffects: [eq])),
        _AndroidEq(eq),
      );
    }
    return JustAudioBackend._(AudioPlayer(), null);
  }

  JustAudioBackend._(this._player, this.equalizer) {
    _indexSub = _player.currentIndexStream.listen(_onIndex);
  }

  final AudioPlayer _player;
  late final StreamSubscription<int?> _indexSub;
  final _advanced = StreamController<void>.broadcast();

  // The playlist holds the current track and, when [setNext] was called, the
  // one that follows. Edits run one after the other; `load` makes the ones
  // still waiting obsolete.
  Future<void> _window = Future<void>.value();
  int _generation = 0;
  int _loadSeq = 0;
  int _index = 0;
  String? _nextPath;
  Clip? _nextClip;

  @override
  final Equalizer? equalizer;

  @override
  Stream<Duration> get position => _player.positionStream;

  @override
  Stream<Duration?> get duration => _player.durationStream;

  @override
  Stream<BackendState> get state => _player.playerStateStream
      .map(
        (s) => switch (s.processingState) {
          ProcessingState.idle => BackendState.idle,
          ProcessingState.loading ||
          ProcessingState.buffering => BackendState.loading,
          ProcessingState.ready =>
            s.playing ? BackendState.playing : BackendState.paused,
          ProcessingState.completed => BackendState.completed,
        },
      )
      // A stream that breaks while playing arrives as an error event.
      .transform(StreamTransformer<BackendState, BackendState>.fromHandlers(
        handleError: (e, st, sink) {
          AppLog.w('player error', e, st);
          sink.add(BackendState.error);
        },
      ));

  @override
  Stream<String?> get streamTitle =>
      _player.icyMetadataStream.map((m) => m?.info?.title);

  @override
  Stream<void> get advanced => _advanced.stream;

  void _onIndex(int? i) {
    if (i == null) return;
    final moved = i == 1 && _index == 0 && _nextPath != null;
    _index = i;
    if (!moved) return;
    _nextPath = null;
    _advanced.add(null);
    // The finished track leaves the playlist: the window is [current] again.
    _enqueue(() => _player.removeAudioSourceAt(0));
  }

  void _enqueue(Future<void> Function() edit) {
    final generation = _generation;
    _window = _window.then((_) async {
      if (generation != _generation) return;
      try {
        await edit();
      } on Object catch (e, st) {
        AppLog.w('gapless window edit failed', e, st);
      }
    });
  }

  @override
  Future<void> setNext(String? path,
      {double volume = 1.0, bool overlap = true, Clip? clip}) {
    _enqueue(() async {
      var wanted = path;
      if (wanted != null && !await File(wanted).exists()) wanted = null;
      if (wanted == _nextPath && (wanted == null || clip == _nextClip)) return;
      // Playback may have moved on while this edit waited: leave it to the
      // next call, which the move itself triggers.
      if (_player.currentIndex != 0) return;
      if (_player.audioSources.length > 1) {
        await _player.removeAudioSourceAt(1);
      }
      _nextPath = null;
      if (wanted != null) {
        await _player.addAudioSource(_fileSource(wanted, clip));
        _nextPath = wanted;
        _nextClip = clip;
      }
    });
    return _window;
  }

  // Only a clip wraps the file: a whole track keeps the plain source.
  static AudioSource _fileSource(String path, Clip? clip) => _clipped(AudioSource.file(path), clip);

  static AudioSource _clipped(UriAudioSource source, Clip? clip) => clip == null
      ? source
      : ClippingAudioSource(
          child: source,
          start: Duration(milliseconds: clip.startMs),
          end: clip.endMs == null ? null : Duration(milliseconds: clip.endMs!),
        );

  void _resetWindow() {
    _generation++;
    _nextPath = null;
    _index = 0;
  }

  /// Two loads one after the other while the player is still activating (the first of a session) leave
  /// just_audio stuck: even the newest load, and every later one, ends «Loading interrupted». stop() frees it.
  Future<void> _setSource(Future<Duration?> Function() set) async {
    final seq = ++_loadSeq;
    try {
      await set();
    } on PlayerInterruptedException catch (e) {
      if (seq != _loadSeq) rethrow; // a newer load of ours replaced this one: expected
      AppLog.w('load interrupted by nothing newer, resetting the player: ${e.message}');
      await _player.stop();
      if (seq != _loadSeq) rethrow;
      await set();
    }
  }

  @override
  Future<void> load(String filePath, {Clip? clip}) async {
    if (!await File(filePath).exists()) {
      throw const BackendException('file missing', fileMissing: true);
    }
    _resetWindow();
    try {
      await _setSource(() => _player.setAudioSource(_fileSource(filePath, clip)));
    } on PlayerInterruptedException catch (e) {
      // Replaced by a newer load, or stopped: expected when skipping quickly.
      AppLog.d('load interrupted: $filePath (${e.message})');
      throw BackendException('load interrupted: ${e.message}', interrupted: true);
    } on Object catch (e, st) {
      AppLog.w('load failed: $filePath', e, st);
      throw BackendException('unplayable file: $e');
    }
  }

  @override
  Future<void> loadUri(
    Uri uri, {
    Map<String, String> headers = const {},
    Clip? clip,
  }) async {
    _resetWindow();
    try {
      // An empty (non-null) map would still start just_audio's local proxy,
      // which breaks HLS: relative segments after a redirect.
      await _setSource(() => _player.setAudioSource(
          _clipped(AudioSource.uri(uri, headers: headers.isEmpty ? null : headers), clip)));
    } on PlayerInterruptedException catch (e) {
      AppLog.d('stream load interrupted: ${uri.host} (${e.message})');
      throw BackendException('load interrupted: ${e.message}', interrupted: true);
    } on Object catch (e, st) {
      AppLog.w('stream load failed: ${uri.host}', e, st);
      throw BackendException('unplayable stream: $e',
          expired: streamLooksExpired(e));
    }
  }

  // play() completes only when playback ends or pauses: never await it.
  @override
  Future<void> play() async {
    _player.play().catchError((Object e, StackTrace st) {
      AppLog.e('play failed', e, st);
    });
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> park() {
    _resetWindow();
    return _player.pause();
  }

  @override
  Future<void> stop() {
    _loadSeq++; // a load in progress must not start again after the stop (see [_setSource])
    return _player.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Duration get positionNow => _player.position;

  @override
  Future<void> dispose() async {
    _generation++;
    _loadSeq++;
    await _indexSub.cancel();
    await _advanced.close();
    await _player.dispose();
  }
}

class _AndroidEq implements Equalizer {
  _AndroidEq(this._eq);

  final AndroidEqualizer _eq;

  @override
  Future<EqBands> bands() async {
    final p = await _eq.parameters;
    return EqBands(
      centerHz: [for (final b in p.bands) b.centerFrequency],
      minDb: p.minDecibels,
      maxDb: p.maxDecibels,
    );
  }

  @override
  Future<void> setEnabled(bool enabled) => _eq.setEnabled(enabled);

  @override
  Future<void> setGains(List<double> gainsDb) async {
    final p = await _eq.parameters;
    for (var i = 0; i < p.bands.length; i++) {
      final g = i < gainsDb.length ? gainsDb[i] : 0.0;
      await p.bands[i].setGain(
        g.clamp(p.minDecibels, p.maxDecibels).toDouble(),
      );
    }
  }
}
