import 'dart:async';

import 'app_log.dart';

/// Runs [f] unawaited, but an error is logged (w, with stack) instead of escaping as an uncaught one.
void fireAndLog(Future<void> f, String label) {
  // The then makes it a real Future<void>: on a Future<bool> passed as one, the void handler is itself a type error.
  unawaited(f.then<void>((_) {}).catchError((Object e, StackTrace st) => AppLog.w('$label failed', e, st)));
}
