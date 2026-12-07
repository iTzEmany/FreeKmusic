import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'app_log.dart';

/// Tracks fire-and-forget background writes so teardown (app exit, tests) can wait for them:
/// Riverpod's onDispose cannot await, and a write still open while a temp dir is deleted fails on Windows.
class PendingWrites {
  PendingWrites._();

  static final Set<Future<void>> _pending = {};

  /// Number of tracked futures still running.
  static int get count => _pending.length;

  /// Keeps [f] until it completes; an error is logged (w), never rethrown to the zone.
  static void track(Future<void> f, [String label = 'background write']) {
    late final Future<void> t;
    t = f
        .catchError((Object e, StackTrace st) => AppLog.w('$label failed', e, st))
        .whenComplete(() => _pending.remove(t));
    _pending.add(t);
  }

  /// Drops the tracking of every future (the writes keep running). Tests only: futures created in a widget
  /// test's FakeAsync zone never complete in real time and would make every later [drain] wait.
  @visibleForTesting
  static void forgetAll() => _pending.clear();

  /// Waits for every tracked future, including ones added meanwhile; gives up (logging) after [timeout].
  static Future<void> drain({Duration timeout = const Duration(seconds: 2)}) async {
    final end = DateTime.now().add(timeout);
    while (_pending.isNotEmpty) {
      final left = end.difference(DateTime.now());
      if (left <= Duration.zero) {
        AppLog.w('PendingWrites.drain timed out, ${_pending.length} still pending');
        return;
      }
      await Future.wait(_pending.toList()).timeout(left, onTimeout: () => const []);
    }
  }
}
