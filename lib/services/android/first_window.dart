import 'dart:async';

import 'package:flutter/widgets.dart';

/// Runs [show] once: as soon as the engine has a window (at once, or when an activity attaches to
/// an engine that started without one), or at the first true of [playing] — playback from the widget,
/// a headset or a car needs the settings the app's root applies to the player.
void onFirstWindow(void Function() show, {Stream<bool>? playing}) {
  final binding = WidgetsBinding.instance;
  bool has() =>
      (binding.lifecycleState ?? AppLifecycleState.detached) != AppLifecycleState.detached ||
      binding.platformDispatcher.views.any((v) => !v.physicalSize.isEmpty);
  if (has()) return show();
  final waiting = _FirstWindow(has, show);
  binding.addObserver(waiting);
  waiting.playing = playing?.listen((on) {
    if (on) waiting.run();
  });
}

class _FirstWindow with WidgetsBindingObserver {
  _FirstWindow(this.has, this.show);

  final bool Function() has;
  final void Function() show;
  StreamSubscription<bool>? playing;
  var _done = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _check();

  @override
  void didChangeMetrics() => _check();

  void _check() {
    if (has()) run();
  }

  void run() {
    if (_done) return;
    _done = true;
    WidgetsBinding.instance.removeObserver(this);
    playing?.cancel().ignore(); // nothing to do if a stream fails to close
    show();
  }
}
