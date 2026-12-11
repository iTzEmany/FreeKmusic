import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/core/pending_writes.dart';

import 'delete_dir.dart';

/// Creates a temp dir removed at teardown (after pending background writes drain). Call inside a test or setUp.
Directory tempDir([String prefix = 'fkm_test_']) {
  final dir = Directory.systemTemp.createTempSync(prefix);
  addTearDown(() async {
    await closeTracked();
    await PendingWrites.drain();
    await deleteDirRetrying(dir);
  });
  return dir;
}

/// A temp dir for a whole group/file: declare it at group level BEFORE the setUpAll that uses it, then call the
/// returned getter inside that setUpAll (or any test). Removed after the last test (drains PendingWrites first).
Directory Function() tempDirAll([String prefix = 'fkm_test_']) {
  Directory? dir;
  Object? createError;
  setUpAll(() {
    try {
      dir = Directory.systemTemp.createTempSync(prefix);
    } on Object catch (e) {
      createError = e; // surfaced by the getter below: a failed create is the cause, not a LateInitializationError
      rethrow;
    }
  });
  tearDownAll(() async {
    await closeTracked();
    await PendingWrites.drain();
    final d = dir;
    if (d != null) await deleteDirRetrying(d);
  });
  return () => dir ?? (throw StateError('tempDirAll: the temp dir was not created ($createError)'));
}

/// A file path inside a fresh [tempDir] (not created). Evaluate it eagerly inside a test/setUp, never in a lazy closure.
File tempFile(String name) => File('${tempDir().path}/$name');

/// Same as [tempFile], as the `file:` provider the stores take (one fixed file per call site).
Future<File> Function() tempFileFn(String name) {
  File? f; // created on first use, so a fake built in a main/group body does not register a teardown there
  return () async => f ??= tempFile(name);
}

final _tracked = <Object>[];

/// Registers [handle] (RandomAccessFile, IOSink, StreamSubscription, Process, Timer, a drift database, or anything
/// with `close()`) to be closed at teardown BEFORE the temp dirs are deleted (Windows refuses to delete open files,
/// errno 32). Returns [handle] so it can wrap the creation: `final db = track(AppDatabase(...))`.
T track<T extends Object>(T handle) {
  if (_tracked.isEmpty) addTearDown(closeTracked);
  _tracked.add(handle);
  return handle;
}

/// Closes every handle given to [track], newest first. Idempotent; [tempDir]/[tempDirAll] call it before deleting.
Future<void> closeTracked() async {
  while (_tracked.isNotEmpty) {
    final h = _tracked.removeLast();
    if (h is StreamSubscription) {
      await h.cancel();
    } else if (h is Timer) {
      h.cancel();
    } else if (h is Process) {
      h.kill();
      await h.exitCode;
    } else {
      await (h as dynamic).close(); // NoSuchMethodError = not closable: a loud test error, not a silent leak
    }
  }
}
