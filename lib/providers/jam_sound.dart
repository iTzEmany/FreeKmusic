import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/db/app_database.dart';
import '../services/audio/codecore_audio_handler.dart';
import '../services/audio/equalizer.dart';
import '../services/jam/jam_listen_recorder.dart';
import '../services/jam/jam_models.dart';
import '../services/jam/jam_output.dart';
import 'database_providers.dart';
import 'jam_ui_models.dart';
import 'settings_providers.dart';

/// What the Jam does on this phone's own speaker: the player, the outputs, the listens,
/// the equalizer and the sleep timer.
mixin JamSound on Notifier<JamUiState> {
  String get ownId;
  Future<JamError?> send(JamCommand cmd);

  JamOutput? _output;
  JamListenRecorder? _listens;

  var _failures = 0; // consecutive: a lap with one bad track goes on

  void itemPlayed(int id) {
    _failures = 0;
    reportTrackEnded(id);
  }

  /// The output cannot play the item [id].
  void itemFailed(int id) {
    _failures++;
    final s = state.jam;
    if (_failures > 3) {
      // Once: pausing a paused Jam loads the same item again, for ever.
      if (s?.playing ?? false) send(const JamCommand.pause());
      return;
    }
    if (s?.rep != JamRepeat.one) {
      send(JamCommand.trackEnded(id)); // skip to the next one
      return;
    }
    // «Ripeti uno» would ignore that report: jump past it (once, by id). A jump plays, so
    // a paused Jam stays on it.
    if (s!.current?.id != id || !s.playing) return;
    final next = s.items.elementAtOrNull(s.currentIndex + 1);
    send(next == null ? const JamCommand.pause() : JamCommand.jump(next.id));
  }

  /// Run before this phone reports the end of a track (the sleep timer's «end of track»).
  Future<void> Function()? beforeTrackEnded;

  bool get playsHere => state.active && (state.jam?.outputs.contains(ownId) ?? false);

  Equalizer? get equalizer => _output?.backend.equalizer;

  /// The library row whose current listen already counted.
  int? get listenedRow => _listens?.heard;

  /// [first], when the local player is playing it past what counts as a listen (its rule).
  int? carriedListen(CodecoreAudioHandler h, int? first) {
    final t = h.currentTrack;
    if (first == null || !h.isPlaying || t?.id != first) return null;
    final p = h.playbackState.value.position;
    return p >= const Duration(seconds: 30) || (t!.durationMs > 0 && p.inMilliseconds * 2 >= t.durationMs) ? first : null;
  }

  /// The user asked for sound here: the sleep timer lets go.
  void Function()? onUserSound;

  void noteUserSound(JamCommand cmd) {
    if (cmd.type == JamCommandType.play || cmd.deviceId == ownId || (cmd.deviceIds?.contains(ownId) ?? false)) onUserSound?.call();
  }

  void startSound(JamOutput output, {required Future<Track?> Function(JamItem) row, required DateTime Function() now, int? carried}) {
    _output = output;
    _failures = 0;
    _listens = JamListenRecorder(
      deviceId: ownId,
      backend: output.backend,
      loadedItemId: () => output.loadedItemId,
      row: row,
      history: () => ref.read(playHistoryRepositoryProvider),
      registerPlay: (id) => ref.read(trackWriteRepositoryProvider).registerPlay(id),
      recordHistory: () => ref.read(settingsProvider).recordHistory,
      now: now,
    )..heard = carried;
  }

  void applySound(JamState s) {
    _listens?.update(s);
    _output?.apply(s); // logs its own failures
  }

  Future<void> stopSound() async {
    await _listens?.dispose();
    _listens = null;
    await _output?.dispose();
    _output = null;
    beforeTrackEnded = null;
    onUserSound = null;
  }

  void reportTrackEnded(int itemId) {
    final before = beforeTrackEnded?.call() ?? Future<void>.value();
    before
        .catchError((Object e, StackTrace st) => AppLog.w('jam: end of track hook failed', e, st))
        .whenComplete(() => send(JamCommand.trackEnded(itemId)));
  }

  /// The sleep timer's fade: this phone's player only.
  Future<void> setFade(double gain) async => _output?.setGain(gain);

  /// Full volume again; if this phone is pausing or leaving the outputs, once it is silent.
  void endFade() {
    if (playsHere && state.jam!.playing) {
      setFade(1).catchError((Object e, StackTrace st) => AppLog.w('jam: volume not restored', e, st));
    } else {
      _output?.releaseGainWhenSilent();
    }
  }

  /// The sleep timer ran out: this phone leaves the outputs while others play, else the
  /// Jam pauses (nobody else would hear it).
  Future<void> sleepNow() async {
    if (!playsHere) return;
    final rest = [for (final d in state.jam!.outputs) if (d != ownId) d];
    // Alone at the end of a track: a paused player is not heard if the track is loaded again.
    if (rest.isEmpty) await _output?.backend.pause();
    final error = await send(switch (rest.length) {
      0 => const JamCommand.pause(),
      1 => JamCommand.setOutput(rest.first),
      _ => JamCommand.setOutputs(rest),
    });
    if (error != null) AppLog.w('jam: sleep timer could not stop this phone: ${error.name}');
  }

  /// Latency compensation changed in the settings.
  void setLatencyMs(int ms) {
    final v = ms.clamp(-500, 1000);
    ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(jamLatencyMs: v));
    _output?.latencyMs = v;
  }

  Future<void> setOutput(String deviceId) =>
      send(JamCommand.setOutput(deviceId));

  /// Turns [deviceId] on or off as an output (at least one stays on).
  Future<void> toggleOutput(String deviceId) {
    final now = state.jam?.outputs ?? const <String>[];
    final next = now.contains(deviceId)
        ? now.where((d) => d != deviceId).toList()
        : [...now, deviceId];
    if (next.isEmpty) return Future.value();
    return send(
      next.length == 1
          ? JamCommand.setOutput(next.first)
          : JamCommand.setOutputs(next),
    );
  }
}
