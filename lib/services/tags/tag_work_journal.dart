import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';
import '../../core/files/file_hash.dart';
import 'tag_backups.dart';

/// A kept journal whose destination was modified this long after it was written belongs to the user again.
const kNewerUserFileMargin = Duration(minutes: 10);

/// With an unreadable journal around, only work files at least this old are swept as orphans.
const kTagWorkOrphanAge = Duration(days: 30);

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

  /// Its `.bak` files without `.json` are deleted by [recover]; a newer user file's original is saved there.
  final TagBackupStore? backups;

  /// The readable journals in [dir] (those of writes that did not finish: the caller's queue is idle).
  Future<List<TagWorkEntry>> entries() async {
    if (!await dir.exists()) return const [];
    final out = <TagWorkEntry>[];
    await for (final f in dir.list()) {
      if (f is! File || p.extension(f.path) != '.json') continue;
      try {
        out.add(await _read(f));
      } on Object {
        continue; // recover() logs it
      }
    }
    return out;
  }

  Future<TagWorkEntry> _read(File f) async =>
      TagWorkEntry.fromJson(p.basenameWithoutExtension(f.path), (await AtomicJsonFile(f).read())! as Map<String, dynamic>);

  File _file(String id) => File(p.join(dir.path, '$id.json'));

  Future<TagWorkEntry> begin({required String id, required String dest, required String orig, required String tmp}) async {
    final e = TagWorkEntry(
      id: id,
      dest: dest,
      orig: orig,
      tmp: tmp,
      newSha: await sha256OfFile(tmp),
      newSize: await File(tmp).length(),
      origSha: await sha256OfFile(orig),
      origSize: await File(orig).length(),
    );
    await AtomicJsonFile(_file(id)).write(e.toJson());
    return e;
  }

  Future<bool> _is(String path, String sha, int size) async {
    final f = File(path);
    return await f.exists() && await f.length() == size && await sha256OfFile(path) == sha;
  }

  /// The destination is the new file, byte for byte.
  Future<bool> isNew(TagWorkEntry e) => _is(e.dest, e.newSha, e.newSize);

  /// The destination is still the original, byte for byte.
  Future<bool> isOriginal(TagWorkEntry e) => _is(e.dest, e.origSha, e.origSize);

  /// The write is done and checked: the journal and the private original copy go.
  Future<void> finish(TagWorkEntry e) async {
    await _delete(_file(e.id).path);
    await _delete(e.tmp);
    if (p.isWithin(dir.path, e.orig)) await _delete(e.orig);
  }

  /// Puts the original back with [install], checks it and finishes. Throws when it cannot: the journal stays.
  Future<void> rollback(TagWorkEntry e) async {
    await _delete(e.tmp); // not needed any more, and the restore copy needs its room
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
  /// fine; a missing one is finished only when its folder is there (else the drive is probably not mounted:
  /// kept); one changed by the user after the journal was written keeps the original as a normal backup;
  /// anything else (truncated) gets the original back. Then removes work files no journal needs.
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
        e = await _read(f);
      } on Object catch (err, st) {
        AppLog.e('tag work journal ${f.path} unreadable, kept', err, st);
        keep.add(f.path);
        unreadable = true;
        continue;
      }
      try {
        if (!await File(e.dest).exists()) {
          if (await Directory(p.dirname(e.dest)).exists()) {
            await finish(e); // the user deleted it
          } else {
            AppLog.w('tag write of ${e.dest}: folder not there (drive not mounted?), journal kept');
            keep.addAll([f.path, e.orig]);
          }
        } else if (await isNew(e) || await isOriginal(e)) {
          await finish(e);
        } else if (backups != null && await _changedLater(f, e)) {
          AppLog.w('${e.dest} changed after the interrupted tag write: original saved as a backup, file left alone');
          if (!p.isWithin(backups!.dir.path, e.orig)) await backups!.add(e.dest, from: e.orig);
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
    final now = DateTime.now();
    await for (final f in dir.list()) {
      if (f is! File || keep.contains(f.path)) continue;
      // Cannot tell what is orphaned with an unreadable journal: only old files go.
      if (unreadable && now.difference(await f.lastModified()) < kTagWorkOrphanAge) continue;
      await _delete(f.path);
    }
    await backups?.removeOrphans();
  }

  Future<bool> _changedLater(File journal, TagWorkEntry e) async =>
      File(e.dest).lastModified().then((m) async => m.isAfter((await journal.lastModified()).add(kNewerUserFileMargin)));
}
