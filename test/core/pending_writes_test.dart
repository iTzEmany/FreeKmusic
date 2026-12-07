import 'dart:async';

import 'package:codecore/core/pending_writes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => PendingWrites.drain(timeout: const Duration(seconds: 1)));

  test('drain waits for a tracked future and the set empties', () async {
    final c = Completer<void>();
    var done = false;
    PendingWrites.track(c.future.then((_) => done = true));
    expect(PendingWrites.count, 1);
    Timer(const Duration(milliseconds: 20), c.complete);
    await PendingWrites.drain();
    expect(done, isTrue);
    expect(PendingWrites.count, 0);
  });

  test('a future added while draining is awaited too', () async {
    final second = Completer<void>();
    var done = false;
    PendingWrites.track(Future<void>.delayed(const Duration(milliseconds: 10)).then((_) {
      PendingWrites.track(second.future.then((_) => done = true));
    }));
    final d = PendingWrites.drain();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(done, isFalse);
    second.complete();
    await d;
    expect(done, isTrue);
    expect(PendingWrites.count, 0);
  });

  test('an error is logged, not thrown, and the future is removed', () async {
    PendingWrites.track(Future<void>.error(StateError('boom')));
    await PendingWrites.drain();
    expect(PendingWrites.count, 0);
  });

  test('drain returns after the timeout with the future still pending', () async {
    final c = Completer<void>();
    PendingWrites.track(c.future);
    await PendingWrites.drain(timeout: const Duration(milliseconds: 50));
    expect(PendingWrites.count, 1);
    c.complete();
    await PendingWrites.drain();
    expect(PendingWrites.count, 0);
  });
}
