import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../data/repositories/offline_repository.dart';
import '../stream/stream_key.dart';

/// The Offline area, `<appSupportDir>/offline` (D-790, D-802): never under the music nor under `stream_cache`.
/// Every delete is for a plain file (or a link itself, never its target) directly inside [root]; a stream key
/// is checked with [isStreamKey] before it names anything (R115).
class OfflineStore {
  OfflineStore(this._repo, this._root);

  final OfflineRepository _repo;
  final Future<Directory> Function() _root;
  Future<void> _tail = Future.value();

  /// Downloads of the runner in progress: while one runs its `.dl-*`/`.part` are not leftovers (set by the runner).
  int inFlight = 0;

  /// One operation at a time: a sweep never sees a file whose row is not written yet.
  Future<T> _locked<T>(Future<T> Function() op) {
    final r = _tail.then((_) => op());
    _tail = r.then((_) {}, onError: (_) {});
    return r;
  }

  /// The runner's partial downloads (`.dl-*`, `<name>.part`): swept only when no download is in flight ([inFlight]).
  static bool _inProgress(String name) => name.endsWith('.part') || name.startsWith('.dl-');

  /// True when [dir] is a real directory named `offline` (not a link, not the app-support folder): the only one swept.
  static bool _sweepable(Directory dir) {
    final ok =
        p.basename(dir.path) == 'offline' &&
        FileSystemEntity.typeSync(dir.path, followLinks: false) == FileSystemEntityType.directory;
    if (!ok) AppLog.w('offline: refused to sweep "${dir.path}"');
    return ok;
  }

  Future<Directory> _dir() async {
    final d = await _root();
    await d.create(recursive: true);
    return d;
  }

  /// Plain name, directly inside the area: the only shape a row or a leftover may have to be touched.
  static bool _plain(String name) => name.isNotEmpty && name == p.basename(name) && name != '.' && name != '..';

  /// The file of [key], or null (no row, bad key, missing, or not a regular file).
  Future<File?> fileFor(String streamKey) async {
    if (!isStreamKey(streamKey)) return null;
    final row = await _repo.byKey(streamKey);
    if (row == null || !_plain(row.fileName)) return null;
    final path = p.join((await _root()).path, row.fileName);
    return FileSystemEntity.typeSync(path, followLinks: false) == FileSystemEntityType.file ? File(path) : null;
  }

  /// Moves the finished download [part] into the area and records it. A bad key leaves everything alone.
  Future<void> put(String streamKey, File part, {required int source}) => _locked(() => _put(streamKey, part, source));

  Future<void> _put(String streamKey, File part, int source) async {
    if (!isStreamKey(streamKey)) throw ArgumentError.value(streamKey, 'streamKey', 'not a stream key');
    final dir = await _dir();
    final base = part.path.endsWith('.part') ? part.path.substring(0, part.path.length - 5) : part.path;
    final ext = p.extension(base);
    final name = '${streamFileName(streamKey)}${ext.isEmpty ? '.audio' : ext}';
    final dest = p.join(dir.path, name);
    final old = await _repo.byKey(streamKey);
    try {
      await part.rename(dest);
    } on FileSystemException {
      await part.copy(dest); // another volume
      await part.delete();
    }
    await _repo.upsert(streamKey, fileName: name, bytes: File(dest).lengthSync(), source: source);
    if (old != null && old.fileName != name) await _unlink(dir, old.fileName);
  }

  Future<void> remove(String streamKey) => _locked(() => _remove(streamKey));

  Future<void> _remove(String streamKey) async {
    final row = await _repo.byKey(streamKey);
    if (row == null) return;
    if (isStreamKey(streamKey)) await _unlink(await _root(), row.fileName);
    await _repo.delete(streamKey);
  }

  /// Empties the area: rows and every direct file of the folder.
  Future<void> clear() => _locked(() async {
    await _repo.deleteAll();
    final dir = await _root();
    if (!dir.existsSync() || !_sweepable(dir)) return;
    for (final e in dir.listSync(followLinks: false)) {
      final n = p.basename(e.path);
      await _sweep(dir, n);
    }
  });

  Future<int> usedBytes() => _repo.totalBytes();

  /// Drops rows and files of keys not in [keep]. [atStart] also drops rows without file and files without row.
  Future<void> reconcile(Set<String> keep, {bool atStart = false}) => _locked(() async {
    final rows = await _repo.all();
    for (final r in rows) {
      if (!keep.contains(r.streamKey)) await _remove(r.streamKey);
    }
    if (!atStart) return;
    final left = await _repo.all();
    for (final r in left) {
      if (await fileFor(r.streamKey) == null) await _repo.delete(r.streamKey);
    }
    final dir = await _root();
    if (!dir.existsSync() || !_sweepable(dir)) return;
    final named = {for (final r in await _repo.all()) r.fileName}; // after the rows without a valid file went
    for (final e in dir.listSync(followLinks: false)) {
      final n = p.basename(e.path);
      if (!named.contains(n)) await _sweep(dir, n);
    }
  });

  /// [_unlink], except that a runner leftover is kept while a download is in flight and a `.dl-*` folder goes whole.
  Future<void> _sweep(Directory dir, String name) async {
    if (!_inProgress(name)) return _unlink(dir, name);
    if (inFlight > 0 || !_plain(name)) return;
    final path = p.join(dir.path, name);
    if (FileSystemEntity.typeSync(path, followLinks: false) != FileSystemEntityType.directory) return _unlink(dir, name);
    try {
      await Directory(path).delete(recursive: true);
    } on FileSystemException catch (e, st) {
      AppLog.w('offline: could not delete $path', e, st);
    }
  }

  /// Deletes [name] inside [dir] when it is a regular file or a link (the link, not what it points to).
  Future<void> _unlink(Directory dir, String name) async {
    if (!_plain(name)) return AppLog.w('offline: refused to delete "$name"');
    final path = p.join(dir.path, name);
    if (!p.isWithin(dir.path, path)) return AppLog.w('offline: refused to delete "$path"');
    try {
      switch (FileSystemEntity.typeSync(path, followLinks: false)) {
        case FileSystemEntityType.file:
          await File(path).delete();
        case FileSystemEntityType.link:
          await Link(path).delete();
        default: // missing or a folder: left alone
      }
    } on FileSystemException catch (e, st) {
      AppLog.w('offline: could not delete $path', e, st);
    }
  }
}
