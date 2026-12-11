import 'dart:async';

import '../../core/app_log.dart';
import 'bluetooth_outputs.dart';

/// Android, app alive: a chosen Bluetooth device connects → the queue already
/// restored plays on from its saved position (R-340). Pure: everything the
/// platform and the player say is injected.
class ResumeOnConnect {
  ResumeOnConnect({
    required Stream<BluetoothOutput> connected,
    required this.chosen,
    required Future<bool> Function() bluetoothActive,
    required this.busy,
    required this.queueReady,
    required this.play,
    this.timeout = const Duration(seconds: 5),
    this.launchTimeout = const Duration(seconds: 20),
    this.poll = const Duration(milliseconds: 250),
    this.cooldown = const Duration(seconds: 3),
    this.now = DateTime.now,
  }) : _active = bluetoothActive {
    _sub = connected.listen((o) => unawaited(_resume(o.address)));
  }

  /// R118: the output may not be Bluetooth yet when the event arrives.
  final Duration timeout, launchTimeout, poll, cooldown;
  final Set<String> Function() chosen;

  /// Something already plays or owns playback (Jam, remote): give up at once.
  final bool Function() busy;

  /// The saved queue is back; false while the start-up restore still runs.
  final bool Function() queueReady;
  final Future<void> Function() play;
  final Future<bool> Function() _active;
  /// The clock of the waits (a seam: tests pass the fake one).
  final DateTime Function() now;
  late final StreamSubscription<BluetoothOutput> _sub;
  bool _waiting = false;
  bool _disposed = false;
  DateTime? _lastPlay;

  /// [address] set: a connection (wait for the Bluetooth output, still chosen);
  /// null: a tap on the «Riprendi» notification (R-341).
  Future<void> _resume(String? address) async {
    if (_waiting) return;
    _waiting = true;
    try {
      if (address != null) {
        if (!chosen().contains(address)) return;
        final end = now().add(timeout);
        while (!await _active()) {
          if (_disposed || !now().isBefore(end)) return;
          await Future<void>.delayed(poll);
        }
        // The user may have un-chosen the device while we waited.
        if (_disposed || !chosen().contains(address)) return;
      }
      // Only «the queue is not back yet» is worth waiting for.
      final end = now().add(launchTimeout);
      while (!queueReady()) {
        if (_disposed || busy() || !now().isBefore(end)) return;
        await Future<void>.delayed(poll);
      }
      final last = _lastPlay;
      if (_disposed ||
          busy() ||
          (last != null && now().difference(last) < cooldown)) {
        return;
      }
      await play();
      _lastPlay = now();
    } on Object catch (e, st) {
      AppLog.w('resume on connect failed', e, st);
    } finally {
      _waiting = false;
    }
  }

  /// A tap on the «Riprendi» notification (the app was closed).
  Future<void> resumeNow() => _resume(null);

  void dispose() {
    _disposed = true;
    unawaited(_sub.cancel());
  }
}
