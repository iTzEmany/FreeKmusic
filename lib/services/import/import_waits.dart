import 'dart:async';

import '../../core/app_log.dart';
import '../net/retry_policy.dart';
import 'import_events.dart';

/// The engine waits before it tries again: YouTube asked to slow down or the
/// network is gone. Waits come one after the other while the failures go on;
/// past the last the import pauses (an import left alone at night must not
/// stop at the first error).
class ImportWaits {
  ImportWaits({required this.networkBackoff, required this.rateLimitBackoff});

  final List<Duration> networkBackoff, rateLimitBackoff;

  final _changes = StreamController<ImportWait?>.broadcast();
  ImportWait? _wait;
  int _retries = 0;
  Completer<void>? _wake;

  /// What the engine waits for before it tries again (null = not waiting).
  ImportWait? get current => _wait;
  Stream<ImportWait?> get changes => _changes.stream;

  void set(ImportWait? wait) {
    _wait = wait;
    if (!_changes.isClosed) _changes.add(wait);
  }

  /// The attempts so far are forgotten: the next failure starts the waits again.
  void resetRetries() => _retries = 0;

  /// Starts the next wait for [reason]; false when the waits are used up.
  bool beforeRetry(ImportEventKind reason) {
    final steps = RetryPolicy(delays: reason == ImportEventKind.rateLimited ? rateLimitBackoff : networkBackoff, jitter: 0);
    final d = steps.nextDelay(_retries);
    if (d == null) {
      _retries = 0;
      return false;
    }
    AppLog.i('import: waiting ${d.inSeconds} s (${reason.name}), try ${++_retries}/${steps.maxRetries}');
    set((reason: reason, until: DateTime.now().add(d)));
    return true;
  }

  Future<void> sleepUntil(DateTime until) async {
    final d = until.difference(DateTime.now());
    if (d <= Duration.zero) return;
    final wake = _wake = Completer<void>();
    await Future.any([Future<void>.delayed(d), wake.future]);
    _wake = null;
  }

  /// Ends a wait at once (the user resumed, paused or cancelled).
  void wakeUp() {
    final w = _wake;
    if (w != null && !w.isCompleted) w.complete();
  }

  void close() => _changes.close();
}
