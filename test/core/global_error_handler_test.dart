import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:codecore/core/global_error_handler.dart';

void main() {
  late List<String> lines;
  late DateTime t;
  final savedFlutter = FlutterError.onError;
  final savedPlatform = PlatformDispatcher.instance.onError;

  setUp(() {
    lines = [];
    t = DateTime(2026);
    installGlobalErrorHandler(
      sink: (m, e, s) => lines.add('$m | $e | ${s != null}'),
      now: () => t,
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
    t = t.add(const Duration(minutes: 1));
    PlatformDispatcher.instance.onError!(StateError('other'), StackTrace.empty);
    expect(lines, hasLength(4));
    expect(lines[2], contains('x98 more'));
    expect(lines[3], contains('other'));
  });
}
