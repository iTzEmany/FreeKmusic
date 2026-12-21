import 'dart:async';

/// Timers driven by hand: [make] is the factory to inject; [fire] runs the oldest armed callback.
class FakeTimers {
  final armed = <(Duration, void Function())>[];
  Timer make(Duration d, void Function() f) {
    final e = (d, f);
    armed.add(e);
    return _FakeTimer(() => armed.remove(e));
  }

  void fire() {
    final e = armed.removeAt(0);
    e.$2();
  }
}

class _FakeTimer implements Timer {
  _FakeTimer(this._onCancel);
  final void Function() _onCancel;
  @override
  void cancel() => _onCancel();
  @override
  bool get isActive => true;
  @override
  int get tick => 0;
}
