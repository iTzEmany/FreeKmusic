import 'dart:async';

import 'app_log.dart';

/// Runs [f] unawaited, but an error is logged (w, with stack) instead of escaping as an uncaught one.
void fireAndLog(Future<void> f, String label) {
  unawaited(f.catchError((Object e, StackTrace st) => AppLog.w('$label failed', e, st)));
}
