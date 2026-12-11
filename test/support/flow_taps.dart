import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';


/// Counts the taps of a user path (flow tests assert the declared number).
class FlowTaps {
  FlowTaps(this.tester);

  final WidgetTester tester;
  int count = 0;

  /// One tap on the first hit-testable match of [target]; waits (real async, then fake time) until [until] shows and [untilGone] is gone.
  Future<void> tap(Finder target, {Finder? until, Finder? untilGone}) async {
    await tester.tap(target.hitTestable().first);
    count++;
    await tester.pump(const Duration(milliseconds: 500)); // route and sheet transitions
    final end = DateTime.now().add(const Duration(seconds: 10));
    bool done() => (until == null || until.evaluate().isNotEmpty) && (untilGone == null || untilGone.evaluate().isEmpty);
    while (!done()) {
      if (DateTime.now().isAfter(end)) throw TestFailure('after tap: $until / gone: $untilGone');
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 100)); // fake time: closing animations need it
    }
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void phoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
