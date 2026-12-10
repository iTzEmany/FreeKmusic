import 'dart:async';

import 'package:codecore/core/startup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The order of lib/main.dart: restore, then the database, then runApp, then the deferred steps.
  test('restore before the database, critical before runApp, deferred after', () async {
    late final Startup s;
    s = Startup(afterFirstFrame: () async => s.trace.add('frame'));
    await s.tolerant('restore', () async {});
    await s.critical('database', () async {});
    s.deferred('countStart', () async {});
    s.deferred('widgetReady', () async {});
    s.firstFrame(() {});
    await s.runDeferred();
    expect(s.trace, ['restore', 'database', 'runApp', 'frame', 'deferred:countStart', 'deferred:widgetReady']);
  });

  test('a failing restore is logged and the start goes on', () async {
    final s = Startup();
    final r = await s.tolerant<int>('restore', () async => throw StateError('boom'));
    await s.critical('database', () async {});
    expect(r, isNull);
    expect(s.trace, ['restore', 'database']);
  });

  test('a critical failure reaches the caller', () async {
    final s = Startup();
    await expectLater(s.critical('database', () async => throw StateError('boom')), throwsStateError);
  });

  test('using the app while deferred steps are pending: no crash, consumers wait', () async {
    final gate = Completer<void>();
    final s = Startup();
    s.deferred('slow', () => gate.future);
    s.deferred('broken', () async => throw StateError('boom'));
    s.firstFrame(() {});
    final run = s.runDeferred();
    var seen = false;
    unawaited(s.deferredDone.then((_) => seen = true));
    await Future<void>.delayed(Duration.zero);
    expect(seen, isFalse); // the app runs; the result is simply not there yet
    gate.complete();
    await run;
    await s.deferredDone;
    expect(seen, isTrue); // the failed step was logged, never thrown
  });
}
