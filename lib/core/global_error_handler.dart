import 'package:flutter/foundation.dart';

import 'app_log.dart';

typedef ErrorSink = void Function(String msg, Object? err, StackTrace? st);

/// One handler for every uncaught error (F-1100): framework errors and async
/// throws outside any `try` all end in the log (so in «Esporta log»). The same
/// error repeating (e.g. once per frame) is logged [maxPerWindow] times per
/// [window], then one summary line: no flood, no loop.
void installGlobalErrorHandler({
  ErrorSink? sink,
  Duration Function()? elapsed, // monotonic: a wall-clock jump never freezes the window
  int maxPerWindow = 5,
  int maxTotalPerWindow = 20,
  Duration window = const Duration(seconds: 30),
}) {
  final log = sink ?? AppLog.e;
  final watch = Stopwatch()..start();
  final clock = elapsed ?? () => watch.elapsed;
  final counts = <String, int>{}; // at most maxTotalPerWindow keys: a key is added only with a logged line
  var windowStart = clock();
  var logged = 0;
  var dropped = 0;

  // The handler itself must never throw: a hostile toString or sink falls back to the runtime type.
  void emit(String msg, Object? err, StackTrace? st) {
    try {
      log(msg, err, st);
    } on Object {
      try {
        log('$msg [${err.runtimeType}]', null, st);
      } on Object {
        // nowhere left to report to
      }
    }
  }

  String textOf(Object error) {
    try {
      final text = '$error';
      return text.length > 120 ? text.substring(0, 120) : text;
    } on Object {
      return '<toString failed>';
    }
  }

  void report(String where, Object error, StackTrace? st) {
    final t = clock();
    if (t - windowStart >= window) {
      counts.forEach((k, n) {
        if (n > maxPerWindow) emit('repeated error: $k x${n - maxPerWindow} more', null, null);
      });
      if (dropped > 0) emit('repeated errors: $dropped more not logged', null, null);
      counts.clear();
      logged = dropped = 0;
      windowStart = t;
    }
    if (logged >= maxTotalPerWindow) {
      dropped++;
      return;
    }
    final key = '${error.runtimeType}: ${textOf(error)}';
    final n = counts[key] = (counts[key] ?? 0) + 1;
    if (n <= maxPerWindow) {
      logged++;
      emit('uncaught error ($where)', error, st);
    }
  }

  final presentInDebug = FlutterError.presentError;
  FlutterError.onError = (details) {
    if (kDebugMode) presentInDebug(details);
    report('flutter', details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, st) {
    report('async', error, st);
    return true;
  };
}
