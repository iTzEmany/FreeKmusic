import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/core/pending_writes.dart';

import 'delete_dir.dart';

/// Creates a temp dir removed at teardown (after pending background writes drain). Call inside a test or setUp.
Directory tempDir([String prefix = 'fkm_test_']) {
  final dir = Directory.systemTemp.createTempSync(prefix);
  addTearDown(() async {
    await PendingWrites.drain();
    await deleteDirRetrying(dir);
  });
  return dir;
}
