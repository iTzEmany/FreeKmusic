import 'dart:async';

import 'package:drift/drift.dart';

import '../../core/fire_and_log.dart';

/// [query] now, then after [writes]. A write for which [slow] holds (every one when null) is read at most once in
/// [every]; any other after [delay], with those that come meanwhile. The last write is always read.
Stream<T> watchPaced<T>(
  Stream<Set<TableUpdate>> writes,
  Future<T> Function() query, {
  required Duration every,
  bool Function(Set<TableUpdate>)? slow,
  Duration delay = Duration.zero,
}) {
  late final StreamController<T> out;
  StreamSubscription<Object?>? sub;
  Timer? cooling, soon;
  var dirty = false;
  var started = 0, shown = 0;

  Future<void> read() async {
    soon?.cancel();
    soon = null;
    cooling?.cancel();
    dirty = false;
    cooling = Timer(every, () {
      cooling = null;
      if (dirty) fireAndLog(read(), 'watch');
    });
    final mine = ++started;
    // An answer older than one already shown is dropped.
    bool wanted() => mine > shown && !out.isClosed && out.hasListener;
    try {
      final value = await query();
      if (!wanted()) return;
      shown = mine;
      out.add(value);
    } on Object catch (e, st) {
      if (wanted()) out.addError(e, st);
    }
  }

  out = StreamController<T>(
    onListen: () {
      sub = writes.listen((u) {
        if (slow?.call(u) ?? true) {
          if (cooling != null) {
            dirty = true;
          } else {
            fireAndLog(read(), 'watch');
          }
        } else if (delay == Duration.zero) {
          fireAndLog(read(), 'watch');
        } else {
          // Not restarted by later writes: a steady stream of them is still read every [delay].
          soon ??= Timer(delay, () => fireAndLog(read(), 'watch'));
        }
      });
      fireAndLog(read(), 'watch');
    },
    onCancel: () async {
      shown = started;
      cooling?.cancel();
      soon?.cancel();
      await sub?.cancel();
    },
  );
  return out.stream;
}
