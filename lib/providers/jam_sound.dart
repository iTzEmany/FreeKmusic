import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/db/app_database.dart';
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

  /// Run before this phone reports the end of a track (the sleep timer's «end of track»).
  Future<void> Function()? beforeTrackEnded;

  bool get playsHere => state.active && (state.jam?.outputs.contains(ownId) ?? false);

  Equalizer? get equalizer => _output?.backend.equalizer;

  void startSound(JamOutput output, {required Future<Track?> Function(JamItem) row, required DateTime Function() now}) {
    _output = output;
    _listens = JamListenRecorder(
      deviceId: ownId,
      backend: output.backend,
      loadedItemId: () => output.loadedItemId,
      row: row,
      history: () => ref.read(playHistoryRepositoryProvider),
      registerPlay: (id) => ref.read(trackWriteRepositoryProvider).registerPlay(id),
      recordHistory: () => ref.read(settingsProvider).recordHistory,
      now: now,
    );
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
  }

  void reportTrackEnded(int itemId) {
    final before = beforeTrackEnded?.call() ?? Future<void>.value();
    before
        .catchError((Object e, StackTrace st) => AppLog.w('jam: end of track hook failed', e, st))
        .whenComplete(() => send(JamCommand.trackEnded(itemId)));
  }

  /// The sleep timer's fade: this phone's player only.
  Future<void> setFade(double gain) async => _output?.setGain(gain);

  /// Full volume again; if this phone just stopped being an output, once it is silent.
  void endFade() {
    if (playsHere) {
      setFade(1).catchError((Object e, StackTrace st) => AppLog.w('jam: volume not restored', e, st));
    } else {
      _output?.releaseGainWhenSilent();
    }
  }

  /// The sleep timer ran out: this phone leaves the outputs while others play, else the
  /// Jam pauses (nobody else would hear it).
  Future<void> sleepNow() async {
    if (!playsHere) return endFade();
    final rest = [for (final d in state.jam!.outputs) if (d != ownId) d];
    _output?.releaseGainWhenSilent();
    final error = await send(switch (rest.length) {
      0 => const JamCommand.pause(),
      1 => JamCommand.setOutput(rest.first),
      _ => JamCommand.setOutputs(rest),
    });
    if (error == null) return;
    AppLog.w('jam: sleep timer could not stop this phone: ${error.name}');
    await setFade(1);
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
