import 'dart:async';

import 'app_log.dart';

/// The start-up in three phases (F-215): critical steps one after the other (what the first
/// frame cannot do without, and what a headless start needs too: restore, settings, database,
/// the widget's ready mark, the instances the providers are overridden with), then `runApp`,
/// then the deferred steps. The deferred phase does not wait for a frame: audio_service may
/// start the app headless (media key, widget, tile), where none is ever drawn.
/// `trace` records the order for the tests.
class Startup {
  final trace = <String>[];
  final _deferred = <(String, Future<void> Function())>[];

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

  /// Queued to run right after `runApp`; nothing in the first frame may depend on its result.
  void deferred(String name, Future<void> Function() step) => _deferred.add((name, step));

  /// Draws the app. After it, [runDeferred] may be started.
  void firstFrame(void Function() runApp) {
    trace.add('runApp');
    runApp();
  }

  /// Runs the deferred steps together, one event-loop turn after `runApp`; each failure is logged.
  Future<void> runDeferred() async {
    await Future<void>.delayed(Duration.zero);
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
  }
}
