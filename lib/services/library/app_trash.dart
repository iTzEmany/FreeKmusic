import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/clock.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/trim_policy.dart';

/// Android: writes a copy of [src] at [dest] through MediaStore (the app cannot create files in the
/// music folders). Returns the real path; null = not applicable here, write with dart:io.
typedef PublishAs = Future<String?> Function(String src, String dest);

enum ReplaceCause { network, deleteRefused, io }

/// Outcome of a replacement or a restore: [cause] is null when it went well.
class ReplaceResult {
  const ReplaceResult.ok({this.trimDropped = false}) : cause = null, detail = null;
  const ReplaceResult.error(ReplaceCause this.cause, [this.detail]) : trimDropped = false;

  /// The new file lasts too differently for the track's trim: it was removed (R-395).
  final bool trimDropped;

  final ReplaceCause? cause;
  final String? detail;
  bool get ok => cause == null;
}

/// One replaced file waiting in the trash.
class AppTrashEntry {
  const AppTrashEntry({
    required this.dir,
    required this.trackId,
    required this.title,
    required this.deletedAt,
    required this.originalPath,
    required this.meta,
  });

  final String dir;
  final int trackId;
  final String title;
  final DateTime deletedAt;
  final String originalPath;

  /// The old column values as written in `meta.json`.
  final Map<String, Object?> meta;

  String get file => p.join(dir, p.basename(originalPath));
}

const kTrashDays = 30;

/// Deletes [path] only when it is a plain entry inside one of [roots] (never a
/// root itself, never through a link): the guard of every deletion of this file (R115).
Future<bool> deleteInside(Iterable<String> roots, String path) async {
  var n = p.normalize(p.absolute(path));
  try {
    // A linked folder inside a root must not lead outside it: resolve the parent, keep the last name.
    final parent = Directory(p.dirname(n));
    if (parent.existsSync()) n = p.join(parent.resolveSymbolicLinksSync(), p.basename(n));
  } on Object catch (e) {
    AppLog.w('cannot resolve $path: $e');
  }
  final inside = roots.any((r) {
    var root = p.normalize(p.absolute(r));
    try {
      if (Directory(root).existsSync()) root = Directory(root).resolveSymbolicLinksSync();
    } on Object catch (_) {
      // shortcut: an unresolvable root is compared as written
      root = p.normalize(p.absolute(r));
    }
    return p.isWithin(root, n);
  });
  if (!inside) {
    AppLog.w('refused to delete outside the app folders: $path');
    return false;
  }
  try {
    final type = await FileSystemEntity.type(n, followLinks: false);
    if (type == FileSystemEntityType.notFound) return true;
    if (type == FileSystemEntityType.link) {
      await Link(n).delete();
    } else if (type == FileSystemEntityType.directory) {
      await Directory(n).delete(recursive: true);
    } else {
      await File(n).delete();
    }
    return true;
  } on Object catch (e, st) {
    AppLog.w('cannot delete $path', e, st);
    return false;
  }
}

/// Deletes the music file [path] the way a replacement does: plain delete first, then the system dialog
/// ([deleteOld], Android). True when the file is gone.
Future<bool> deleteMusicFile(
  String path, {
  Future<void> Function(String path)? deleteFile,
  Future<List<String>> Function(List<String> paths)? deleteOld,
}) async {
  try {
    await (deleteFile?.call(path) ?? File(path).delete());
  } on Object catch (e) {
    AppLog.w('old file not deleted directly: $e');
    try {
      await deleteOld?.call([path]);
    } on Object catch (e2, st) {
      AppLog.w('system delete failed', e2, st);
    }
  }
  return !await File(path).exists();
}

/// `<appSupportDir>/trash/<trackId>-<ms>/` holds the file a replacement removed
/// plus `meta.json` (written last, so a folder without it is an unfinished copy).
class AppTrash {
  AppTrash({
    required this.supportDir,
    required this.db,
    DateTime Function()? clock,
    this.deleteFile,
    this.deleteOld,
    this.publishAs,
  }) : clock = clock ?? DateTime.now;

  /// The delete path of a music file (same as the replacement's): [deleteFile] replaceable in tests,
  /// [deleteOld] the Android system dialog.
  final Future<void> Function(String path)? deleteFile;
  final Future<List<String>> Function(List<String> paths)? deleteOld;
  final PublishAs? publishAs;

  final Future<String> Function() supportDir;
  final AppDatabase db;
  final DateTime Function() clock;

  static String trashOf(String support) => p.join(support, 'trash');
  static String betterOf(String support) => p.join(support, 'better');

  /// Copies [t]'s file in, checks the size, then writes `meta.json`.
  Future<AppTrashEntry> put(Track t) async {
    final root = trashOf(await supportDir());
    final now = clock();
    var dir = p.join(root, '${t.id}-${now.millisecondsSinceEpoch}');
    for (var i = 1; await Directory(dir).exists(); i++) {
      dir = p.join(root, '${t.id}-${now.millisecondsSinceEpoch}-$i'); // same ms: never share a folder
    }
    try {
      await Directory(dir).create(recursive: true);
      final copy = await File(t.path).copy(p.join(dir, p.basename(t.path)));
      if (await copy.length() != await File(t.path).length()) {
        throw const FileSystemException('trash copy has another size');
      }
      final meta = <String, Object?>{
        'trackId': t.id,
        'title': t.title,
        'deletedAtMs': now.millisecondsSinceEpoch,
        'path': t.path,
        'format': t.format,
        'bitrateKbps': t.bitrateKbps,
        'sizeBytes': t.sizeBytes,
        'mtimeMs': t.mtimeMs,
        'durationMs': t.durationMs,
        'sha256': t.sha256,
        'sampleRateHz': t.sampleRateHz,
        'bitDepth': t.bitDepth,
        'channels': t.channels,
        'trimStartMs': t.trimStartMs,
        'trimEndMs': t.trimEndMs,
      };
      await File(p.join(dir, 'meta.json')).writeAsString(jsonEncode(meta), flush: true);
      return _parse(dir, meta)!;
    } on Object {
      await deleteInside([root], dir);
      rethrow;
    }
  }

  AppTrashEntry? _parse(String dir, Map<String, Object?> m) {
    final id = m['trackId'], ms = m['deletedAtMs'], path = m['path'];
    if (id is! int || ms is! int || path is! String) return null;
    return AppTrashEntry(
      dir: dir,
      trackId: id,
      title: (m['title'] as String?) ?? '',
      deletedAt: DateTime.fromMillisecondsSinceEpoch(ms),
      originalPath: path,
      meta: m,
    );
  }

  /// The finished entries, newest first.
  Future<List<AppTrashEntry>> list() async {
    final root = Directory(trashOf(await supportDir()));
    final out = <AppTrashEntry>[];
    if (!await root.exists()) return out;
    await for (final d in root.list(followLinks: false)) {
      if (d is! Directory) continue;
      try {
        final m = jsonDecode(await File(p.join(d.path, 'meta.json')).readAsString());
        final e = m is Map<String, Object?> ? _parse(d.path, m) : null;
        if (e != null && await File(e.file).exists()) out.add(e);
      } on Object catch (e, st) {
        AppLog.w('trash entry ${d.path} unreadable', e, st);
      }
    }
    out.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return out;
  }

  Future<void> remove(AppTrashEntry e) async =>
      deleteInside([trashOf(await supportDir())], e.dir);

  /// Puts the old file back at its place and the old values in the same row,
  /// after dropping the new file (the one the app made) and before dropping the entry.
  /// The new file goes first through the replacement's delete path: a refusal leaves everything as it was.
  Future<ReplaceResult> restore(AppTrashEntry e) async {
    final dest = e.originalPath;
    final part = File('$dest.restore');
    try {
      final row = await (db.select(db.tracks)..where((t) => t.id.equals(e.trackId))).getSingleOrNull();
      // The track left the library meanwhile: a file with no row would be silent and orphaned.
      if (row == null) return const ReplaceResult.error(ReplaceCause.io, 'no track');
      final m = e.meta;
      final cur = row.path;
      // A file that is not the replaced one stays untouched.
      if (cur != dest && await File(dest).exists()) {
        return ReplaceResult.error(ReplaceCause.io, 'exists');
      }
      if (cur != dest && await (db.select(db.tracks)..where((t) => t.path.equals(dest))).getSingleOrNull() != null) {
        return ReplaceResult.error(ReplaceCause.io, 'path taken');
      }
      // The new file: same folder and name, another extension (never anything else).
      final newFile = cur != dest &&
          p.dirname(cur) == p.dirname(dest) &&
          p.basenameWithoutExtension(cur) == p.basenameWithoutExtension(dest) &&
          await File(cur).exists();
      Future<bool> dropNew() async => !newFile || await deleteMusicFile(cur, deleteFile: deleteFile, deleteOld: deleteOld);
      String? published;
      if (publishAs != null) {
        // Old file first at its place (another extension: no clash), then the new one goes; a refusal removes it again.
        if (cur == dest && await File(dest).exists() && !await deleteMusicFile(dest, deleteFile: deleteFile, deleteOld: deleteOld)) {
          return const ReplaceResult.error(ReplaceCause.deleteRefused);
        }
        published = await publishAs!(e.file, dest);
        if (published != null && published != dest) {
          await deleteMusicFile(published, deleteFile: deleteFile, deleteOld: deleteOld);
          return const ReplaceResult.error(ReplaceCause.io, 'name taken');
        }
        if (published != null && !await dropNew()) {
          await deleteMusicFile(dest, deleteFile: deleteFile, deleteOld: deleteOld);
          return const ReplaceResult.error(ReplaceCause.deleteRefused);
        }
      }
      if (published == null) {
        await File(e.file).copy(part.path);
        if (await part.length() != await File(e.file).length()) {
          return const ReplaceResult.error(ReplaceCause.io, 'size');
        }
        if (!await dropNew()) return const ReplaceResult.error(ReplaceCause.deleteRefused);
        await part.rename(dest);
      }
      var trimDropped = false;
      await db.transaction(() async {
      // The old file comes back with the points it had (an entry from before the trim has no keys: the policy decides).
      final hasTrimMeta = m.containsKey('trimStartMs');
      await (db.update(db.tracks)..where((t) => t.id.equals(e.trackId))).write(
        TracksCompanion(
          path: Value(dest),
          format: Value(m['format'] as String? ?? row.format),
          bitrateKbps: Value(m['bitrateKbps'] as int?),
          sizeBytes: Value(m['sizeBytes'] as int? ?? row.sizeBytes),
          mtimeMs: Value(m['mtimeMs'] as int? ?? row.mtimeMs),
          durationMs: Value(m['durationMs'] as int? ?? row.durationMs),
          sha256: Value(m['sha256'] as String?),
          sampleRateHz: Value(m['sampleRateHz'] as int?),
          bitDepth: Value(m['bitDepth'] as int?),
          channels: Value(m['channels'] as int?),
          trimStartMs: hasTrimMeta ? Value(m['trimStartMs'] as int?) : const Value.absent(),
          trimEndMs: hasTrimMeta ? Value(m['trimEndMs'] as int?) : const Value.absent(),
          trimUpdatedAt: hasTrimMeta && (row.trimStartMs != null || row.trimEndMs != null || m['trimStartMs'] != null || m['trimEndMs'] != null)
              ? Value(nowMs())
              : const Value.absent(),
        ),
      );
      if (!hasTrimMeta) {
        final drop = TrimPolicy.onDurationChanged(row, m['durationMs'] as int? ?? row.durationMs, nowMs());
        if (drop != null) await (db.update(db.tracks)..where((t) => t.id.equals(e.trackId))).write(drop);
        trimDropped = drop != null;
      }
      });
      await remove(e);
      return ReplaceResult.ok(trimDropped: trimDropped);
    } on Object catch (err, st) {
      AppLog.w('trash restore failed', err, st);
      return ReplaceResult.error(ReplaceCause.io, '$err');
    } finally {
      try {
        if (await part.exists()) await part.delete(); // a failed copy leaves no partial file
      } on Object catch (e2) {
        AppLog.w('cannot remove ${part.path}: $e2');
      }
    }
  }

  /// Deletes what is older than [kTrashDays] days: entries of `trash/` and
  /// leftover downloads of `better/`, nothing else. Returns how many.
  Future<int> sweep([DateTime? at]) async {
    final now = at ?? clock();
    final support = await supportDir();
    final roots = [trashOf(support), betterOf(support)];
    var n = 0;
    for (final r in roots) {
      final dir = Directory(r);
      if (!await dir.exists()) continue;
      await for (final x in dir.list(followLinks: false)) {
        DateTime when;
        try {
          when = (await x.stat()).modified;
          if (r == roots.first && x is Directory) {
            final m = jsonDecode(await File(p.join(x.path, 'meta.json')).readAsString());
            final ms = m is Map ? m['deletedAtMs'] : null;
            // A wrong clock must not destroy a fresh file: the later of the two dates counts.
            if (ms is int) {
              final d = DateTime.fromMillisecondsSinceEpoch(ms);
              if (d.isAfter(when) && !d.isAfter(now)) when = d; // a future date is ignored
            }
          }
        } on Object {
          when = (await x.stat()).modified; // no meta.json: an unfinished copy ages by its folder
        }
        if (when.isAfter(now)) when = now; // never trust a future date
        if (now.difference(when).inDays >= kTrashDays && await deleteInside([r], x.path)) n++;
      }
    }
    return n;
  }
}
