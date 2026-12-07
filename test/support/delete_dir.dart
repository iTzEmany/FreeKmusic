import 'dart:io';

import 'package:codecore/core/pending_writes.dart';

/// Deletes [dir] for a test teardown. On Windows a background write that is still closing its file (errno 32)
/// makes the first attempts fail, so it retries for a few seconds before giving up.
Future<void> deleteDirRetrying(Directory dir) async {
  await PendingWrites.drain();
  for (var i = 0;; i++) {
    try {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
      return;
    } on FileSystemException {
      if (i >= 50) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}
