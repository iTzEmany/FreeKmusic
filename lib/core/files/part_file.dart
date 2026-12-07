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
/// code used before this helper) and [PartFile.reserve] (the final name is taken now with an exclusive-create
/// placeholder, the part is `<target>.job<id>.part`, so two jobs never share a name or a part).
class PartFile {
  PartFile.at(this.target) : _placeholder = false, file = File('$target$partSuffix');

  PartFile._reserved(this.target, String jobId)
    : _placeholder = true,
      file = File('$target.$_jobTag$jobId$partSuffix');

  /// Reserves `<dir>/<base>.<ext>` (or the first free `<base> (k).<ext>`) with an empty placeholder.
  /// [jobId] defaults to a random token; it must not contain a dot or a path separator.
  static Future<PartFile> reserve(String dir, String base, String ext, {String? jobId}) async {
    final target = await claimFreePath(p.join(dir, '$base.$ext'));
    return PartFile._reserved(target, jobId ?? _newJobId());
  }

  static const _jobTag = 'job';
  static final _rng = Random();
  static String _newJobId() => _rng.nextInt(1 << 32).toRadixString(36);

  /// The final path.
  final String target;

  /// Where the bytes go until [commit].
  final File file;

  final bool _placeholder;

  /// Renames the part over the final name (atomic; it replaces the placeholder of [reserve]) and returns it.
  Future<File> commit() => file.rename(target);

  /// Drops the part and, for [reserve], the placeholder. Best effort: a leftover is cleaned by [sweep] at the
  /// next start, and a failing cleanup must not hide the error that made us abort.
  Future<void> abort() async {
    await _deleteQuiet(file);
    if (_placeholder) await _deleteQuiet(File(target));
  }

  static Future<void> _deleteQuiet(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } on FileSystemException catch (e, st) {
      AppLog.w('part file: cannot delete ${f.path}', e, st);
    }
  }

  static final _jobPart = RegExp(r'^(.*)\.job[0-9a-z]+\.part$');

  /// Deletes the [partSuffix] files directly in [dir] and the empty placeholders of [reserve] they belong to.
  /// For startup only: a running job's part would go too. A placeholder is removed only when it is empty.
  static Future<void> sweep(Directory dir) async {
    if (!await dir.exists()) return;
    try {
      await for (final e in dir.list()) {
        if (e is! File || !isPartPath(e.path)) continue;
        final placeholder = _jobPart.firstMatch(e.path)?.group(1);
        await _deleteQuiet(e);
        if (placeholder != null) {
          final f = File(placeholder);
          if (await f.exists() && await f.length() == 0) await _deleteQuiet(f);
        }
      }
    } on FileSystemException catch (e, st) {
      AppLog.w('part file: ${dir.path} not swept', e, st);
    }
  }
}
