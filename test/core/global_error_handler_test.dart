import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:codecore/core/global_error_handler.dart';

void main() {
  late List<String> lines;
  late Duration t;
  final savedFlutter = FlutterError.onError;
  final savedPlatform = PlatformDispatcher.instance.onError;

  setUp(() {
    lines = [];
    t = Duration.zero;
    installGlobalErrorHandler(
      sink: (m, e, s) => lines.add('$m | $e | ${s != null}'),
      elapsed: () => t,
      maxPerWindow: 2,
    );
  });
  tearDown(() {
    FlutterError.onError = savedFlutter;
    PlatformDispatcher.instance.onError = savedPlatform;
  });

  test('an async error outside any try reaches the log with its stack', () {
    final handled = PlatformDispatcher.instance.onError!(StateError('boom'), StackTrace.current);
    expect(handled, isTrue);
    expect(lines.single, contains('boom'));
    expect(lines.single, endsWith('true'));
  });

  test('a framework error reaches the log', () {
    FlutterError.onError!(FlutterErrorDetails(exception: 'widget broke', stack: StackTrace.current));
    expect(lines.single, contains('widget broke'));
  });

  test('the same error is limited per window, then one summary line', () {
    for (var i = 0; i < 100; i++) {
      PlatformDispatcher.instance.onError!(StateError('again'), StackTrace.empty);
    }
    expect(lines, hasLength(2));
    t += const Duration(minutes: 1);
    PlatformDispatcher.instance.onError!(StateError('other'), StackTrace.empty);
    expect(lines, hasLength(4));
    expect(lines[2], contains('x98 more'));
    expect(lines[3], contains('other'));
  });

  void fire(Object e) => PlatformDispatcher.instance.onError!(e, StackTrace.empty);

  test('the window rolls exactly at its length, not before', () {
    fire('x');
    fire('x');
    fire('x'); // third: summarised later
    t = const Duration(seconds: 29, milliseconds: 999);
    fire('x');
    expect(lines, hasLength(2));
    t = const Duration(seconds: 30);
    fire('x');
    expect(lines, hasLength(4)); // summary x2 more (3 + 1 over 2 = 2), then logged again
    expect(lines[2], contains('x2 more'));
    // the next window starts at 30 s, not at 0: still closed at 59 s
    t = const Duration(seconds: 59);
    fire('x');
    fire('x');
    expect(lines, hasLength(5));
    fire('y');
    expect(lines, hasLength(6));
  });

  test('a key hit exactly maxPerWindow times gives no summary', () {
    fire('x');
    fire('x');
    t += const Duration(minutes: 1);
    fire('z');
    expect(lines.where((l) => l.contains('repeated')), isEmpty);
  });

  test('the key holds the runtime type and a cut text', () {
    fire(StateError('same'));
    fire(ArgumentError('same'));
    fire(StateError('same'));
    fire(StateError('same'));
    expect(lines, hasLength(3)); // the third StateError is over the limit; the ArgumentError is its own key
    final long = 'a' * 200;
    for (var i = 0; i < 3; i++) {
      fire('$long$i'); // differ only after char 120: one key
    }
    expect(lines, hasLength(5));
  });

  test('distinct messages share a global cap per window, with one summary', () {
    for (var i = 0; i < 500; i++) {
      fire(StateError('frame $i'));
    }
    expect(lines, hasLength(20));
    t += const Duration(minutes: 1);
    fire('next');
    expect(lines, hasLength(22));
    expect(lines[20], contains('480 more'));
  });

  test('a hostile toString and a throwing sink never escape the handler', () {
    expect(() => fire(_Hostile()), returnsNormally);
    expect(lines.single, contains('_Hostile'));
    var calls = 0;
    installGlobalErrorHandler(sink: (m, e, s) => throw StateError('sink ${calls++}'), elapsed: () => t);
    expect(() => fire('boom'), returnsNormally);
    expect(calls, 2); // the fallback was tried too
  });
}

class _Hostile {
  @override
  String toString() => throw StateError('no text');
}
