import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';
import 'tag_backups.dart';

/// One tag write in flight: the file it replaces, the saved original, the new copy and their fingerprints.
class TagWorkEntry {
  const TagWorkEntry({
    required this.id,
    required this.dest,
    required this.orig,
    required this.tmp,
    required this.newSha,
    required this.newSize,
    required this.origSha,
    required this.origSize,
  });

  factory TagWorkEntry.fromJson(String id, Map<String, dynamic> m) => TagWorkEntry(
    id: id,
    dest: m['dest'] as String,
    orig: m['orig'] as String,
    tmp: m['tmp'] as String,
    newSha: m['newSha'] as String,
    newSize: m['newSize'] as int,
    origSha: m['origSha'] as String,
    origSize: m['origSize'] as int,
  );

  final String id, dest, orig, tmp, newSha, origSha;
  final int newSize, origSize;

  Map<String, Object> toJson() => {
    'dest': dest,
    'orig': orig,
    'tmp': tmp,
    'newSha': newSha,
    'newSize': newSize,
    'origSha': origSha,
    'origSize': origSize,
  };
}

/// Records, before a tagged copy replaces a user's file, enough to put the original back after a crash:
/// `<dir>/<id>.json` (written atomically) names the destination, the saved original and both fingerprints.
/// Deleted when the write is verified or the original is back and verified. One writer at a time (the caller's queue).
class TagWorkJournal {
  TagWorkJournal({required this.dir, required this.install, this.backups});

  final Directory dir;

  /// Moves [from] over [to] (consumes [from]); the same install the write used.
  final Future<void> Function(String from, String to) install;

  /// Its `.bak` files without `.json` are deleted by [recover].
  final TagBackupStore? backups;

  File _file(String id) => File(p.join(dir.path, '$id.json'));

  Future<TagWorkEntry> begin({required String id, required String dest, required String orig, required String tmp}) async {
    final e = TagWorkEntry(
      id: id,
      dest: dest,
      orig: orig,
      tmp: tmp,
      newSha: await sha256Of(tmp),
      newSize: await File(tmp).length(),
      origSha: await sha256Of(orig),
      origSize: await File(orig).length(),
    );
    await AtomicJsonFile(_file(id)).write(e.toJson());
    return e;
  }

  Future<bool> _is(String path, String sha, int size) async {
    final f = File(path);
    return await f.exists() && await f.length() == size && await sha256Of(path) == sha;
  }

  /// The destination is the new file, byte for byte.
  Future<bool> isNew(TagWorkEntry e) => _is(e.dest, e.newSha, e.newSize);

  /// The write is done and checked: the journal and the private original copy go.
  Future<void> finish(TagWorkEntry e) async {
    await _delete(_file(e.id).path);
    await _delete(e.tmp);
    if (p.isWithin(dir.path, e.orig)) await _delete(e.orig);
  }

  /// Puts the original back with [install], checks it and finishes. Throws when it cannot: the journal stays.
  Future<void> rollback(TagWorkEntry e) async {
    if (!await _is(e.dest, e.origSha, e.origSize)) {
      final side = File(p.join(dir.path, '${e.id}.restore${p.extension(e.dest)}'));
      try {
        await File(e.orig).copy(side.path);
        await install(side.path, e.dest);
      } finally {
        if (await side.exists()) await side.delete();
      }
      if (!await _is(e.dest, e.origSha, e.origSize)) {
        throw FileSystemException('original not back after restore', e.dest);
      }
    }
    await finish(e);
  }

  Future<void> _delete(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }

  /// At startup: finishes what a crash interrupted. A destination that is the new file or the original is
  /// fine; anything else (truncated) gets the original back. Then removes work files no journal needs.
  Future<void> recover() async {
    if (!await dir.exists()) return;
    final keep = <String>{};
    var unreadable = false;
    final journals = [
      await for (final f in dir.list())
        if (f is File && p.extension(f.path) == '.json') f,
    ];
    for (final f in journals) {
      final TagWorkEntry e;
      try {
        e = TagWorkEntry.fromJson(p.basenameWithoutExtension(f.path), (await AtomicJsonFile(f).read())! as Map<String, dynamic>);
      } on Object catch (err, st) {
        AppLog.e('tag work journal ${f.path} unreadable, kept', err, st);
        keep.add(f.path);
        unreadable = true;
        continue;
      }
      try {
        if (!await File(e.dest).exists() || await isNew(e) || await _is(e.dest, e.origSha, e.origSize)) {
          await finish(e);
        } else {
          AppLog.w('tag write interrupted, restoring ${e.dest}');
          await rollback(e);
        }
      } on Object catch (err, st) {
        AppLog.e('tag work journal ${f.path} kept: original not restored', err, st);
        keep.addAll([f.path, e.orig]);
      }
    }
    if (unreadable) return; // cannot tell what is orphaned
    await for (final f in dir.list()) {
      if (f is File && !keep.contains(f.path)) await _delete(f.path);
    }
    await backups?.removeOrphans(keep: keep);
  }
}
