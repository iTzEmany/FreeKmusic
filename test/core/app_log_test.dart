import 'package:flutter_test/flutter_test.dart';

import 'package:codecore/core/app_log.dart';

void main() {
  test('AppLog.e with error and stack never throws (no file under flutter test)', () {
    expect(() => AppLog.e('x', StateError('y'), StackTrace.current), returnsNormally);
  });
}
