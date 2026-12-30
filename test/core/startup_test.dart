import 'dart:io';

import 'package:codecore/core/startup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('critical steps, then runApp, then the deferred ones; no frame is needed', () async {
    final s = Startup();
    await s.tolerant('restore', () async {});
    await s.critical('database', () async {});
    s.deferred('countStart', () async {});
    s.firstFrame(() {});
    await s.runDeferred(); // headless: nothing ever draws a frame, the deferred phase still ends
    expect(s.trace, ['restore', 'database', 'runApp', 'deferred:countStart']);
  });

  test('a failing restore is logged and the start goes on', () async {
    final s = Startup();
    final r = await s.tolerant<int>('restore', () async => throw StateError('boom'));
    await s.critical('database', () async {});
    expect(r, isNull);
    expect(s.trace, ['restore', 'database']);
  });

  test('a critical failure reaches the caller; a deferred one is only logged', () async {
    final s = Startup();
    await expectLater(s.critical('database', () async => throw StateError('boom')), throwsStateError);
    s.deferred('broken', () async => throw StateError('boom'));
    await s.runDeferred();
  });

  // main.dart cannot run in a test: its real order is read from the source, so moving a step breaks this.
  test('main.dart: restore, database, widget ready, then runApp, then the deferred phase', () {
    final src = File('lib/main.dart').readAsStringSync();
    final order = [
      "startup.tolerant('restore'",
      "startup.critical('database'",
      "startup.critical('widgetReady'",
      'startup.firstFrame(',
      'startup.runDeferred()',
    ].map(src.indexOf).toList();
    expect(order, everyElement(isNonNegative));
    expect(order, orderedEquals([...order]..sort()));
  });

  test('main.dart: the D-1549 one-off step runs before the settings store is handed out', () {
    final src = File('lib/main.dart').readAsStringSync();
    final step = src.indexOf('await store.migratePlayerBarsD1549();');
    expect(step, isNonNegative);
    expect(step, lessThan(src.indexOf('return store;')));
  });
}
