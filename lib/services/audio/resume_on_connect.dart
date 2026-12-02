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
    required this.mayPlay,
    required this.play,
    this.timeout = const Duration(seconds: 5),
    this.launchTimeout = const Duration(seconds: 20),
    this.poll = const Duration(milliseconds: 250),
  }) : _active = bluetoothActive {
    _sub = connected.listen((o) => unawaited(_onConnected(o)));
  }

  /// R118: the output may not be Bluetooth yet when the event arrives.
  final Duration timeout, launchTimeout, poll;
  final Set<String> Function() chosen;
  final bool Function() mayPlay;
  final Future<void> Function() play;
  final Future<bool> Function() _active;
  late final StreamSubscription<BluetoothOutput> _sub;
  bool _waiting = false;
  bool _disposed = false;

  Future<void> _onConnected(BluetoothOutput o) async {
    if (_waiting || !chosen().contains(o.address)) return;
    _waiting = true;
    try {
      final end = DateTime.now().add(timeout);
      while (!await _active()) {
        if (_disposed || !DateTime.now().isBefore(end)) return;
        await Future<void>.delayed(poll);
      }
      // Asked again now: the user may have started something while we waited.
      if (_disposed || !mayPlay()) return;
      await play();
    } on Object catch (e, st) {
      AppLog.w('resume on connect failed', e, st);
    } finally {
      _waiting = false;
    }
  }

  /// A tap on the «Riprendi» notification (the app was closed): the queue may
  /// not be restored yet, so it waits for it, then plays like a connection would.
  Future<void> resumeNow() async {
    try {
      final end = DateTime.now().add(launchTimeout);
      while (!mayPlay()) {
        if (_disposed || !DateTime.now().isBefore(end)) return;
        await Future<void>.delayed(poll);
      }
      await play();
    } on Object catch (e, st) {
      AppLog.w('resume from notification failed', e, st);
    }
  }

  void dispose() {
    _disposed = true;
    unawaited(_sub.cancel());
  }
}
