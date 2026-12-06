import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';
import '../../core/uuid.dart';
import 'tag_writer.dart';

Future<String> sha256Of(String path) async => (await sha256.bind(File(path).openRead()).first).toString();

/// One saved original of a file whose tags were rewritten.
class TagBackup {
  const TagBackup({
    required this.id,
    required this.path,
    required this.createdAt,
    required this.sizeBytes,
  });

  final String id;

  /// Where the file lived (and where a restore puts it back).
  final String path;
  final DateTime createdAt;
  final int sizeBytes;
}

/// What a file looks like after we replaced it (for the DB row).
class FileStamp {
  const FileStamp(this.sizeBytes, this.mtimeMs);

  final int sizeBytes, mtimeMs;
}

/// Puts [src] in place of [dest] atomically. When the two are on different
/// partitions (`rename` fails) it copies next to [dest] first, so [dest] is
/// still replaced by a rename and never left half-written.
Future<void> installFile(
  String src,
  String dest, {
  Future<void> Function(String from, String to)? rename,
}) async {
  Future<void> mv(String a, String b) =>
      rename != null ? rename(a, b) : File(a).rename(b).then((_) {});
  try {
    await mv(src, dest);
    return;
  } on FileSystemException catch (e) {
    AppLog.i('rename across partitions, copying: ${e.message}');
  }
  final side = '$dest.codecore-new';
  try {
    await File(src).copy(side);
    await mv(side, dest);
  } finally {
    final f = File(side);
    if (await f.exists()) await f.delete();
  }
  await File(src).delete();
}

Future<FileStamp> stampOf(String path) async {
  final st = await File(path).stat();
  return FileStamp(st.size, st.modified.millisecondsSinceEpoch);
}

/// Android keeps fewer originals than desktop (200 / 2 GiB): the phone's storage is smaller.
const kAndroidTagBackupMaxCount = 50;
const kAndroidTagBackupMaxBytes = 512 << 20;

/// The last [maxCount] originals, or [maxBytes] of them, whichever is less.
class TagBackupStore {
  /// [install] puts a restored file back (MediaStore files cannot be renamed over); default [installFile].
  TagBackupStore(this.dir, {this.maxCount = 200, this.maxBytes = 2 << 30, this.install, this.workDir});

  final Directory dir;

  /// The tag-write journals' folder: a `.bak` a journal names as its original is never deleted here
  /// (the rollback needs it). Null: nothing is pinned.
  final Directory? workDir;
  final int maxCount, maxBytes;
  final Future<void> Function(String from, String to)? install;

  final _changes = StreamController<void>.broadcast();

  /// Fires after a backup is added or deleted, so lists can refresh.
  Stream<void> get changes => _changes.stream;

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  File _data(String id) => File(p.join(dir.path, '$id.bak'));
  File _meta(String id) => File(p.join(dir.path, '$id.json'));

  /// The saved bytes of [b].
  File dataFile(TagBackup b) => _data(b.id);

  /// Ids of the backups a journal in [workDir] still needs; [all] when a journal is unreadable (cannot tell).
  Future<({Set<String> ids, bool all})> _pins() async {
    final ids = <String>{};
    var all = false;
    final w = workDir;
    if (w == null || !await w.exists()) return (ids: ids, all: false);
    await for (final f in w.list()) {
      if (f is! File || p.extension(f.path) != '.json') continue;
      try {
        final o = (jsonDecode(await f.readAsString()) as Map<String, dynamic>)['orig'] as String;
        if (p.isWithin(dir.path, o)) ids.add(p.basenameWithoutExtension(o));
      } on Object catch (e, st) {
        AppLog.w('unreadable tag work journal ${f.path}: every backup kept', e, st);
        all = true;
      }
    }
    return (ids: ids, all: all);
  }

  /// Saves a copy of [originalPath] (or of [from], the saved bytes of that file) as a backup of [originalPath].
  Future<TagBackup> add(String originalPath, {String? from}) async {
    try {
      await dir.create(recursive: true);
      final id = '${DateTime.now().millisecondsSinceEpoch}-${newUuid().substring(0, 8)}';
      final src = File(from ?? originalPath);
      await src.copy(_data(id).path);
      final size = await _data(id).length();
      final b = TagBackup(
        id: id,
        path: originalPath,
        createdAt: DateTime.now(),
        sizeBytes: size,
      );
      await AtomicJsonFile(_meta(id)).write({
        'path': originalPath,
        'createdAt': b.createdAt.millisecondsSinceEpoch,
        'size': size,
      });
      await prune(keep: id);
      _notify();
      return b;
    } on FileSystemException catch (e, st) {
      AppLog.e('tag backup failed: $originalPath', e, st);
      throw TagWriteException(TagWriteReason.backupFailed, e.message);
    }
  }

  /// Newest first.
  Future<List<TagBackup>> list() async {
    if (!await dir.exists()) return const [];
    final out = <TagBackup>[];
    await for (final f in dir.list()) {
      if (f is! File || p.extension(f.path) != '.json') continue;
      final id = p.basenameWithoutExtension(f.path);
      try {
        final m = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        if (!await _data(id).exists()) continue;
        out.add(TagBackup(
          id: id,
          path: m['path'] as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(m['createdAt'] as int),
          sizeBytes: m['size'] as int,
        ));
      } on Object catch (e, st) {
        AppLog.w('unreadable tag backup entry ${f.path}', e, st);
      }
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  Future<void> delete(TagBackup b) async {
    final pins = await _pins();
    if (pins.all || pins.ids.contains(b.id)) {
      AppLog.w('tag backup ${b.id} kept: a write journal needs it');
      return;
    }
    for (final f in [_data(b.id), _meta(b.id)]) {
      if (await f.exists()) await f.delete();
    }
    _notify();
  }

  /// Deletes every file in the backup folder (originals, leftovers, unreadable entries) except what a journal needs.
  Future<void> clearAll() async {
    if (!await dir.exists()) return;
    final pins = await _pins();
    for (final f in await dir.list().toList()) {
      if (f is! File) continue;
      final name = p.basename(f.path);
      final ext = p.extension(name);
      if (pins.ids.contains(name.split('.').first) || (pins.all && (ext == '.bak' || ext == '.json'))) continue;
      await f.delete();
    }
    _notify();
  }

  /// `.bak` files whose `.json` is missing (a crash between the two), except those a journal needs.
  Future<void> removeOrphans() async {
    if (!await dir.exists()) return;
    final pins = await _pins();
    await for (final f in dir.list()) {
      if (f is File &&
          p.extension(f.path) == '.bak' &&
          !pins.all &&
          !pins.ids.contains(p.basenameWithoutExtension(f.path)) &&
          !await _meta(p.basenameWithoutExtension(f.path)).exists()) {
        AppLog.w('tag backup without metadata removed: ${f.path}');
        await f.delete();
      }
    }
  }

  /// Puts the saved original back where it came from, through the same install a tag write uses, and checks it.
  Future<FileStamp> restore(TagBackup b) async {
    if (!await _data(b.id).exists()) {
      throw const TagWriteException(TagWriteReason.notFound, 'backup missing');
    }
    // In the backup folder: the music folders refuse side files on Android.
    final tmp = File(p.join(dir.path, '${b.id}.${newUuid().substring(0, 8)}.restore'));
    try {
      await _data(b.id).copy(tmp.path);
      await (install ?? installFile)(tmp.path, b.path);
      if (await sha256Of(b.path) != await sha256Of(_data(b.id).path)) {
        throw const TagWriteException(TagWriteReason.verifyFailed, 'restored file differs from the backup');
      }
    } on FileSystemException catch (e, st) {
      AppLog.e('tag backup restore failed: ${b.path}', e, st);
      throw TagWriteException(TagWriteReason.ioError, e.message);
    } finally {
      if (await tmp.exists()) await tmp.delete();
    }
    return stampOf(b.path);
  }

  Future<void> prune({String? keep}) async {
    final all = await list();
    var total = 0;
    for (var i = 0; i < all.length; i++) {
      total += all[i].sizeBytes;
      if ((i >= maxCount || total > maxBytes) && all[i].id != keep) {
        await delete(all[i]);
      }
    }
  }
}
