import 'dart:async';

import 'package:flutter/widgets.dart';

/// The hub's housekeeping timer: every 5 s in the foreground, every 30 s
/// while the app is hidden or paused (the LAN beacon goes quiet with it).
class QuietSweep {
  QuietSweep({
    required this.tick,
    required this.onQuiet,
    AppLifecycleState? initial,
    this.awake = const Duration(seconds: 5),
    this.asleep = const Duration(seconds: 30),
  }) {
    _listener = AppLifecycleListener(onStateChange: (s) => _set(_isQuiet(s)));
    _set(_isQuiet(initial ?? WidgetsBinding.instance.lifecycleState));
  }

  final void Function() tick;
  final void Function(bool quiet) onQuiet;
  final Duration awake, asleep;
  late final AppLifecycleListener _listener;
  Timer? _timer;
  bool? _quiet;

  static bool _isQuiet(AppLifecycleState? s) =>
      s == AppLifecycleState.hidden || s == AppLifecycleState.paused;

  void _set(bool quiet) {
    if (quiet == _quiet) return;
    _quiet = quiet;
    _timer?.cancel();
    _timer = Timer.periodic(quiet ? asleep : awake, (_) => tick());
    onQuiet(quiet);
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _listener.dispose();
  }
}
