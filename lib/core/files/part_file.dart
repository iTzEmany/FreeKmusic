import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

import '../app_log.dart';

/// Suffix of a file still being written. Folders that hold finished files (stream cache, offline store, podcasts)
/// recognise leftovers by it, so every in-progress file in the app ends with it: use [isPartPath], never a literal.
const partSuffix = '.part';

bool isPartPath(String path) => path.endsWith(partSuffix);

/// The final path a [partSuffix] file at [path] stands for (the name without the suffix).
String partTarget(String path) => isPartPath(path) ? path.substring(0, path.length - partSuffix.length) : path;

/// Takes [path] or its first free `<name> (k).<ext>` sibling by creating it exclusively (never overwrites,
/// safe against another job taking the same name at the same time). The empty file is the caller's to fill or remove.
Future<String> claimFreePath(String path) async {
  for (var k = 1; ; k++) {
    final c = k == 1 ? path : '${p.withoutExtension(path)} ($k)${p.extension(path)}';
    try {
      await File(c).create(exclusive: true);
      return c;
    } on FileSystemException {
      if (!await File(c).exists() && !await Directory(c).exists()) rethrow;
    }
  }
}

/// A file written under a temporary name and put in place only when complete.
///
/// Two ways in: [PartFile.at] (the final name is already decided; the part is `<target>.part`, exactly the name the
/// code used before this helper) and [PartFile.reserve] (the final name is reserved in memory, nothing is created
/// at it; the part is `<target>.job<id>.part`, so two jobs never share a name or a part).
class PartFile {
  PartFile.at(this.target) : _reserved = false, file = File('$target$partSuffix');

  PartFile._reserved(this.target, String jobId)
    : _reserved = true,
      file = File(p.join(p.dirname(target), _partName(p.basename(target), jobId)));

  /// Reserves `<dir>/<base>.<ext>` (or the first free `<base> (k).<ext>`) for this process: a name is free when no
  /// live reservation holds it and nothing (not even a dangling link) exists at it. [jobId] defaults to a random
  /// token; it must not contain a dot or a path separator.
  static Future<PartFile> reserve(String dir, String base, String ext, {String? jobId}) async {
    final path = p.join(dir, '$base.$ext');
    for (var k = 1; ; k++) {
      final c = k == 1 ? path : '${p.withoutExtension(path)} ($k)${p.extension(path)}';
      // No await between the check and the add: two callers never get the same name.
      if (_taken.contains(c) || FileSystemEntity.typeSync(c, followLinks: false) != FileSystemEntityType.notFound) {
        continue;
      }
      _taken.add(c);
      return PartFile._reserved(c, jobId ?? _newJobId());
    }
  }

  static const _jobTag = 'job';
  static const _maxNameBytes = 255;
  static final _taken = <String>{};
  static final _rng = Random();
  static String _newJobId() => _rng.nextInt(1 << 32).toRadixString(36);

  /// `<name>.job<id>.part`, with the stem of [name] cut (on a character boundary) so the whole name fits a file system.
  static String _partName(String name, String jobId) {
    final ext = p.extension(name);
    final tail = '$ext.$_jobTag$jobId$partSuffix';
    var stem = p.withoutExtension(name);
    while (stem.isNotEmpty && utf8.encode(stem).length + utf8.encode(tail).length > _maxNameBytes) {
      stem = String.fromCharCodes(stem.runes.take(stem.runes.length - 1));
    }
    return '$stem$tail';
  }

  /// The final path.
  final String target;

  /// Where the bytes go until [commit].
  final File file;

  final bool _reserved;
  bool _done = false;

  void _release() {
    if (_reserved) _taken.remove(target);
  }

  /// Renames the part over the final name (atomic) and returns it. A reserved name that got a file meanwhile is not
  /// overwritten: that throws and the caller aborts.
  Future<File> commit() async {
    try {
      if (_reserved && FileSystemEntity.typeSync(target, followLinks: false) != FileSystemEntityType.notFound) {
        throw PathExistsException(target, const OSError('name taken meanwhile'));
      }
      final f = await file.rename(target);
      _done = true;
      return f;
    } finally {
      _release();
    }
  }

  /// Drops the part and frees a reserved name. Best effort: a leftover is cleaned by [sweep] at the next start, and a
  /// failing cleanup must not hide the error that made us abort. After [commit] it does nothing.
  Future<void> abort() async {
    if (_done) return;
    _release();
    await _deleteQuiet(file);
  }

  static Future<void> _deleteQuiet(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } on FileSystemException catch (e, st) {
      AppLog.w('part file: cannot delete ${f.path}', e, st);
    }
  }

  /// Deletes the [partSuffix] files directly in [dir]. For startup only: a running job's part would go too.
  static Future<void> sweep(Directory dir) async {
    if (!await dir.exists()) return;
    try {
      await for (final e in dir.list()) {
        if (e is File && isPartPath(e.path)) await _deleteQuiet(e);
      }
    } on FileSystemException catch (e, st) {
      AppLog.w('part file: ${dir.path} not swept', e, st);
    }
  }
}
