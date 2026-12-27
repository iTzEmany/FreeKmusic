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
    _errorSub = _player.errorStream.listen(_onPlayerError);
  }

  final AudioPlayer _player;
  late final StreamSubscription<int?> _indexSub;
  late final StreamSubscription<PlayerException> _errorSub;
  final _advanced = StreamController<void>.broadcast();

  // What [state] says besides the player's own states: errors, and the «idle» they swallow.
  final _told = StreamController<BackendState>.broadcast();
  int _loading = 0; // loads in flight: they report their own failures
  bool _broken = false; // failed and not loaded again
  String? _badNext; // prepared when the player failed: kept out of the window until another source loads
  String? _path; // of the last load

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

  // Every 200 ms: `positionStream` ticks every 16 ms when there is no length (a live radio), screen off too.
  @override
  // Not the place of an error event: Android sends it with the position of the last pause, seek or rebuffer.
  late final Stream<Duration> position =
      _player.createPositionStream().where((_) => _player.playbackEvent.errorCode == null);

  @override
  Stream<Duration?> get duration => _player.durationStream;

  // An error leaves the player «idle» with a code: that idle is the error, told once by [_onPlayerError].
  @override
  Stream<BackendState> get state => Stream<BackendState>.multi((out) {
        final states = _player.playerStateStream.listen((s) {
          if (s.processingState == ProcessingState.idle && _player.playbackEvent.errorCode != null) return;
          out.add(switch (s.processingState) {
            ProcessingState.idle => BackendState.idle,
            ProcessingState.loading || ProcessingState.buffering => BackendState.loading,
            ProcessingState.ready => s.playing ? BackendState.playing : BackendState.paused,
            ProcessingState.completed => BackendState.completed,
          });
        }, onDone: out.close);
        final told = _told.stream.listen(out.add);
        out.onCancel = () async {
          await told.cancel();
          await states.cancel();
        };
      }, isBroadcast: true);

  // just_audio tells errors only here. Any error stops the native player, whichever item it names
  // (its index is the playing one): the handler reopens what was playing.
  void _onPlayerError(PlayerException e) {
    if (_loading > 0) {
      AppLog.d('player error during a load: ${e.code} ${e.message}');
      return;
    }
    AppLog.w('player error ${e.code} (item ${e.index}): ${e.message}');
    _broken = true;
    _badNext = _nextPath ?? _badNext;
    _resetWindow();
    // just_audio still says «playing»: the next source would start on its own.
    _player.pause().catchError((Object err, StackTrace st) => AppLog.w('pause after error failed', err, st));
    _told.add(BackendState.error);
  }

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
      if (wanted != null && (wanted == _badNext || !await File(wanted).exists())) wanted = null;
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
    _loading++;
    _broken = false;
    try {
      try {
        await set();
      } on PlayerInterruptedException catch (e) {
        if (seq != _loadSeq) rethrow; // a newer load of ours replaced this one: expected
        AppLog.w('load interrupted by nothing newer, resetting the player: ${e.message}');
        await _player.stop();
        if (seq != _loadSeq) rethrow;
        await set();
      }
    } on Object catch (e) {
      // The failed load's «idle» was swallowed with its error code: say it here.
      if (e is! PlayerInterruptedException && seq == _loadSeq) _told.add(BackendState.idle);
      rethrow;
    } finally {
      _loading--;
    }
  }

  @override
  Future<void> load(String filePath, {Clip? clip}) async {
    if (!await File(filePath).exists()) {
      throw const BackendException('file missing', fileMissing: true);
    }
    _resetWindow();
    if (filePath != _path) _badNext = null;
    _path = filePath;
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
    _badNext = _path = null;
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
  Future<void> stop() async {
    _loadSeq++; // a load in progress must not start again after the stop (see [_setSource])
    await _player.stop();
    if (_broken) _told.add(BackendState.idle); // its «idle» was swallowed
    _broken = false;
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
    await _errorSub.cancel();
    await _told.close();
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
