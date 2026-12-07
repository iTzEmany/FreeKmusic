import 'dart:async';

import 'package:codecore/core/pending_writes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs after each test's own teardowns (tempDir has drained by then): forgets writes tracked in a widget
/// test's FakeAsync zone, which never complete and would otherwise leak into every later drain.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  tearDown(PendingWrites.forgetAll);
  await testMain();
}
