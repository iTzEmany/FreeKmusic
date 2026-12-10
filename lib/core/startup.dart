import 'dart:async';

import 'app_log.dart';

/// The start-up in three phases (F-215): critical steps one after the other (what the first
/// frame cannot do without: restore, settings, database, the instances the providers are
/// overridden with), then `runApp`, then the deferred steps once the first frame is on screen.
/// `trace` records the order for the tests.
class Startup {
  Startup({this.afterFirstFrame});

  /// Resolves when the first frame is on screen (the binding's, or a fake in tests).
  final Future<void> Function()? afterFirstFrame;
  final trace = <String>[];
  final _deferred = <(String, Future<void> Function())>[];
  final _done = Completer<void>();

  /// A step the first frame needs: errors go to the caller.
  Future<T> critical<T>(String name, Future<T> Function() step) async {
    trace.add(name);
    return step();
  }

  /// A critical step that must not stop the start (a pending restore that fails): logged, null returned.
  Future<T?> tolerant<T>(String name, Future<T> Function() step) async {
    trace.add(name);
    try {
      return await step();
    } on Object catch (e, st) {
      AppLog.e('start-up step «$name» failed', e, st);
      return null;
    }
  }

  /// Queued to run after the first frame; nothing in the first frame may depend on its result
  /// (what does must await [deferredDone]).
  void deferred(String name, Future<void> Function() step) => _deferred.add((name, step));

  /// Draws the app. After it, [runDeferred] may be started.
  void firstFrame(void Function() runApp) {
    trace.add('runApp');
    runApp();
  }

  /// Completes (never with an error) when every deferred step has finished.
  Future<void> get deferredDone => _done.future;

  /// Waits for the first frame, then runs the deferred steps together; each failure is logged.
  Future<void> runDeferred() async {
    await afterFirstFrame?.call();
    await Future.wait([
      for (final (name, step) in _deferred)
        () async {
          trace.add('deferred:$name');
          try {
            await step();
          } on Object catch (e, st) {
            AppLog.w('deferred start-up step «$name» failed', e, st);
          }
        }(),
    ]);
    _done.complete();
  }
}
