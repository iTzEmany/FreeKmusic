import 'package:flutter/foundation.dart';

import 'app_log.dart';

typedef ErrorSink = void Function(String msg, Object? err, StackTrace? st);

/// One handler for every uncaught error (F-1100): framework errors and async
/// throws outside any `try` all end in the log (so in «Esporta log»). The same
/// error repeating (e.g. once per frame) is logged [maxPerWindow] times per
/// [window], then one summary line: no flood, no loop.
void installGlobalErrorHandler({
  ErrorSink? sink,
  DateTime Function()? now,
  int maxPerWindow = 5,
  Duration window = const Duration(seconds: 30),
}) {
  final log = sink ?? AppLog.e;
  final clock = now ?? DateTime.now;
  final counts = <String, int>{};
  var windowStart = clock();

  void report(String where, Object error, StackTrace? st) {
    final t = clock();
    if (t.difference(windowStart) >= window) {
      counts.forEach((k, n) {
        if (n > maxPerWindow) log('repeated error: $k x${n - maxPerWindow} more', null, null);
      });
      counts.clear();
      windowStart = t;
    }
    final text = '$error';
    final key = '${error.runtimeType}: ${text.length > 120 ? text.substring(0, 120) : text}';
    final n = counts[key] = (counts[key] ?? 0) + 1;
    if (n <= maxPerWindow) log('uncaught error ($where)', error, st);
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
