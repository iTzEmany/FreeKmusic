import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Writes [bytes] to [file] so a reader sees the old content or the new one, never half of it:
/// a temp file in the same folder, `flush(flushToDisk: true)`, then `rename` over [file].
/// Never blocks the UI thread (async I/O only). Not safe for two concurrent calls on the same
/// [file] (they share the temp name): use [AtomicJsonFile] for that.
/// [beforeRename] is a test seam: a throw there simulates a kill between the temp file and the rename.
Future<void> writeAtomic(File file, List<int> bytes, {Future<void> Function()? beforeRename}) async {
  final tmp = File('${file.path}.tmp');
  final raf = await tmp.open(mode: FileMode.write);
  try {
    await raf.writeFrom(bytes);
    await raf.flush();
  } finally {
    await raf.close();
  }
  await beforeRename?.call();
  await tmp.rename(file.path);
}

/// A JSON file written with [writeAtomic], one write at a time, with a `.bak` copy on demand.
/// shortcut: no in-memory cache here (the owner keeps its own, see `JsonFileStore`), upgrade if a second owner needs one.
class AtomicJsonFile {
  AtomicJsonFile(this.file);

  final File file;
  File get backupFile => File('${file.path}.bak');
  File get tmpFile => File('${file.path}.tmp');

  Future<void> _tail = Future.value();

  /// Test seam, see [writeAtomic].
  Future<void> Function()? beforeRename;

  /// Queues a write behind the running one; completes when this write is on disk, throws if it failed
  /// (a failed write does not stop the next ones).
  Future<void> write(Object? json) {
    final bytes = utf8.encode(jsonEncode(json));
    final done = _tail.then((_) => writeAtomic(file, bytes, beforeRename: beforeRename));
    _tail = done.then<void>((_) {}, onError: (Object _) {});
    return done;
  }

  /// The decoded content; null when the file does not exist. Throws [FormatException] when it is not JSON (or is `null`).
  Future<Object?> read() => _read(file);

  /// Same for the `.bak` copy.
  Future<Object?> readBackup() => _read(backupFile);

  static Future<Object?> _read(File f) async {
    if (!await f.exists()) return null;
    return jsonDecode(utf8.decode(await f.readAsBytes())) ?? (throw const FormatException('null document'));
  }

  /// Copies the current file to `.bak` (atomically, after the pending writes); false when there is no file.
  Future<bool> makeBackup() {
    final done = _tail.then((_) async {
      if (!await file.exists()) return false;
      await writeAtomic(backupFile, await file.readAsBytes());
      return true;
    });
    _tail = done.then<void>((_) {}, onError: (Object _) {});
    return done;
  }
}
