import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/core/fire_and_log.dart';

void main() {
  test('a failing future is swallowed (logged), not an uncaught error', () async {
    final uncaught = <Object>[];
    await runZonedGuarded(() async {
      fireAndLog(Future<void>.error(StateError('boom')), 'test');
      await Future<void>.delayed(Duration.zero);
    }, (e, _) => uncaught.add(e));
    expect(uncaught, isEmpty);
  });

  test('a failing Future<bool> is swallowed too', () async {
    final uncaught = <Object>[];
    await runZonedGuarded(() async {
      fireAndLog(Future<bool>.error(StateError('boom')), 'test');
      await Future<void>.delayed(Duration.zero);
    }, (e, _) => uncaught.add(e));
    expect(uncaught, isEmpty);
  });
}
