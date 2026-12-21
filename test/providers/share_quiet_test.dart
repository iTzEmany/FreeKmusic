import 'package:codecore/providers/share_quiet.dart';
// ignore: depend_on_referenced_packages -- ships with flutter_test
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('hidden -> quiet and a 30 s sweep, resumed -> awake and 5 s', () {
    fakeAsync((fa) {
      final quiet = <bool>[];
      var ticks = 0;
      final s = QuietSweep(tick: () => ticks++, onQuiet: quiet.add, initial: AppLifecycleState.resumed);
      fa.elapse(const Duration(seconds: 10));
      expect(ticks, 2);
      WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      ticks = 0;
      fa.elapse(const Duration(seconds: 60));
      expect(ticks, 2);
      WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      fa.elapse(const Duration(seconds: 10));
      expect(quiet, [false, true, false]);
      s.cancel();
      expect(fa.periodicTimerCount, 0);
    });
  });
}
