import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'wait_until.dart';

/// Counts the taps of a user path (flow tests assert the declared number).
class FlowTaps {
  FlowTaps(this.tester);

  final WidgetTester tester;
  int count = 0;

  /// One tap on the first hit-testable match of [target]; waits (real async, then fake time) until [until] shows.
  Future<void> tap(Finder target, {required Finder until}) async {
    await tester.tap(target.hitTestable().first);
    count++;
    await tester.pump(const Duration(milliseconds: 500)); // route and sheet transitions
    await pumpUntil(tester, () => until.evaluate().isNotEmpty, reason: 'after tap: $until');
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void phoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
