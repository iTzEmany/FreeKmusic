import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // libflutter_linux_gtk exports part of _Unwind_*: loaded first, any Rust backtrace crashes the app (D-1559).
  test('the Linux runner links libgcc_s before Flutter', () {
    final cmake = File('linux/runner/CMakeLists.txt').readAsStringSync();
    final gcc = cmake.indexOf('"-Wl,--push-state,--no-as-needed" gcc_s');
    final flutter = cmake.indexOf(RegExp(r'target_link_libraries\(\$\{BINARY_NAME\} PRIVATE flutter\)'));
    expect(gcc, isNonNegative);
    expect(flutter, greaterThan(gcc));
  });
}
