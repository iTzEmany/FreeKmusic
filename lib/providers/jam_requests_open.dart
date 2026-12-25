import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whoever wants the requests sheet opened (notification tap, back to the foreground) calls [JamRequestsOpen.open].
class JamRequestsOpen extends Notifier<int> {
  var _taken = 0;

  @override
  int build() => 0;

  void open() => state++;

  /// Whether a call of [open] is still unserved: a request made before the shell is up is not lost.
  bool take() {
    if (_taken == state) return false;
    _taken = state;
    return true;
  }
}

final jamRequestsOpenProvider = NotifierProvider<JamRequestsOpen, int>(JamRequestsOpen.new);

/// True while the sheet is up: there is only one.
class JamRequestsSheetShown extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final jamRequestsSheetShownProvider = NotifierProvider<JamRequestsSheetShown, bool>(JamRequestsSheetShown.new);

/// The clock of the countdowns (overridden in tests).
final jamClockProvider = Provider<DateTime Function()>((_) => DateTime.now);
