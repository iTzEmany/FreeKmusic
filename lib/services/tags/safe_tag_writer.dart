import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/uuid.dart';
import '../memory/disk_space.dart';
import 'tag_backups.dart';
import '../../core/tags/tag_reader.dart';
import 'tag_work_journal.dart';
import 'tag_writer.dart';

/// The only way tags reach a file: check the free space, write on a copy, read the copy back and
/// compare, keep the original (a [backups] entry, or `<workDir>/<id>.orig` for files just created),
/// record it all in a [TagWorkJournal], swap the copy in with the install, then read the destination
/// back and compare its hash. Any failure puts the original back (verified); if even that fails the
/// journal and the copy stay and [recoverInterrupted] retries at startup.
class SafeTagWriter {
  SafeTagWriter({
    required this.writer,
    required this.reader,
    required this.workDir,
    required this.backups,
    this.rename,
    this.install,
    this.freeSpace,
  }) {
    journal = TagWorkJournal(
      dir: workDir,
      install: install ?? (a, b) => installFile(a, b, rename: rename),
      backups: backups,
    );
  }

  final TagWriter writer;
  final TagReader reader;
  final Directory workDir;
  final TagBackupStore backups;

  /// Replaceable in tests to force the cross-partition path.
  final Future<void> Function(String from, String to)? rename;

  /// Replaces [installFile] where a rename cannot (Android MediaStore files).
  final Future<void> Function(String from, String to)? install;

  /// Free bytes where [workDir] is; null (unknown) lets the write go on. Replaceable in tests.
  final Future<int?> Function(String dir)? freeSpace;

  late final TagWorkJournal journal;

  /// Room kept on top of the two copies.
  static const spaceMargin = 16 << 20;
  static bool _spaceUnknownLogged = false;

  /// One queue per work folder, shared by every instance (a provider rebuild must not run a recovery
  /// or a backup clear beside a live write).
  static final _queues = <String, Future<void>>{};

  Future<T> _enqueue<T>(Future<T> Function() job) {
    final key = p.normalize(workDir.absolute.path);
    final run = (_queues[key] ?? Future.value()).then((_) => job());
    _queues[key] = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  /// Startup: finishes the writes a crash interrupted (see [TagWorkJournal.recover]); queued behind the running write.
  Future<void> recoverInterrupted() => _enqueue(journal.recover);

  /// «Svuota» of the tag copies, queued so it never overlaps a write.
  Future<void> clearBackups() => _enqueue(backups.clearAll);

  /// Puts a saved original back, queued so it never overlaps a write.
  Future<FileStamp> restoreBackup(TagBackup b) => _enqueue(() => backups.restore(b));

  static String formatOf(String path) =>
      p.extension(path).replaceFirst('.', '').toLowerCase();

  /// null when [path] can be written, otherwise why not. Opens the file for
  /// appending (changes nothing) to detect read-only media.
  Future<TagWriteReason?> check(String path) async {
    if (!writer.supports(formatOf(path))) return TagWriteReason.unsupported;
    final f = File(path);
    if (!await f.exists()) return TagWriteReason.notFound;
    try {
      final h = await f.open(mode: FileMode.append);
      await h.close();
    } on FileSystemException {
      return TagWriteReason.readOnly;
    }
    return null;
  }

  /// Writes [changes] into [path]; resolves to the file's new size and date.
  /// One write at a time, so two edits never race on the same file.
  /// [backup] false for files Codecore just created: nothing of the user's
  /// to keep, and it must not evict their manual-edit backups.
  Future<FileStamp> write(String path, TagChanges changes, {bool backup = true}) =>
      _enqueue(() => _write(path, changes, backup));

  Future<FileStamp> _write(String path, TagChanges changes, bool backup) async {
    final why = await check(path);
    if (why != null) throw TagWriteException(why);
    // A journal still here is a failed rollback: the file may be damaged, so its bytes are no original.
    if ((await journal.entries()).any((e) => e.dest == path)) {
      throw const TagWriteException(TagWriteReason.ioError, 'recovery pending');
    }
    final tmp = File(p.join(
      workDir.path,
      '${newUuid()}.${formatOf(path)}',
    ));
    try {
      await workDir.create(recursive: true);
      final size = await File(path).length();
      final free = await (freeSpace ?? (d) async => (await diskSpaceOf(d))?.freeBytes)(workDir.path);
      if (free == null) {
        if (!_spaceUnknownLogged) AppLog.i('free space unknown, tag write goes on');
        _spaceUnknownLogged = true;
      } else if (free < 2 * size + spaceMargin) {
        throw TagWriteException(TagWriteReason.ioError, 'not enough free space ($free bytes)');
      }
      final before = await reader.read(path);
      await File(path).copy(tmp.path);
      await writer.write(tmp.path, changes);
      final after = await reader.read(tmp.path);
      final problem = tagMismatch(before, after, changes, format: formatOf(path));
      if (problem != null) {
        throw TagWriteException(TagWriteReason.verifyFailed, problem);
      }
      final id = newUuid();
      final String orig;
      if (backup) {
        orig = backups.dataFile(await backups.add(path)).path;
      } else {
        orig = p.join(workDir.path, '$id.orig');
        await File(path).copy(orig);
      }
      final entry = await journal.begin(id: id, dest: path, orig: orig, tmp: tmp.path);
      if (!await journal.isOriginal(entry)) {
        await journal.finish(entry); // nothing was installed: the file is someone else's now
        throw const TagWriteException(TagWriteReason.verifyFailed, 'file changed while the copy was made');
      }
      try {
        await journal.install(tmp.path, path);
        if (!await journal.isNew(entry)) {
          throw const TagWriteException(TagWriteReason.verifyFailed, 'file on disk differs from the tagged copy');
        }
      } on Object catch (e, st) {
        AppLog.e('tag install failed, putting the original back: $path', e, st);
        try {
          await journal.rollback(entry);
        } on Object catch (e2, st2) {
          AppLog.e('original NOT restored, journal kept for the next start: $path', e2, st2);
        }
        if (e is TagWriteException) rethrow;
        throw TagWriteException(TagWriteReason.ioError, e is FileSystemException ? e.message : '$e');
      }
      await journal.finish(entry);
      return await stampOf(path);
    } on TagWriteException catch (e) {
      AppLog.w('tag write refused for $path: ${e.reason.name} ${e.detail ?? ''}');
      rethrow;
    } on FileSystemException catch (e, st) {
      AppLog.e('tag write I/O error: $path', e, st);
      throw TagWriteException(TagWriteReason.ioError, e.message);
    } finally {
      try {
        if (await tmp.exists()) await tmp.delete();
      } on FileSystemException catch (e, st) {
        AppLog.w('cannot remove work copy ${tmp.path}', e, st);
      }
    }
  }
}

/// What differs between the tags read from the copy and what we wrote (and
/// what must not have changed), or null when all is as expected.
///
/// The reader is not a perfect mirror of the file, so it is forgiving where
/// it is known to be: for MP3 it reports TPE2 (album artist) as the artist,
/// so a written artist or album artist may come back as either; and FLAC
/// years (`YEAR` comment) are not read at all. The files themselves were
/// checked with ffprobe (see the real-file test).
String? tagMismatch(
  TagInfo before,
  TagInfo after,
  TagChanges c, {
  String format = '',
}) {
  String? bad(String name, Object? want, Object? got) =>
      want == got ? null : '$name: "$got" instead of "$want"';
  final artists = {after.artist, after.albumArtist};
  // A multi-artist string may be read back whole while the album artist
  // written is its first name: accept any single name inside it too.
  final names = <String?>{
    for (final a in artists.nonNulls) ...[a, ...a.split(RegExp(r'\s*[,;&]\s*'))],
  };
  // Only the album artist (the first artist) may be a part of the string read back.
  String? inArtists(String name, String? want, Set<String?> pool) =>
      want == null || pool.contains(want.trim())
      ? null
      : '$name: "$want" not found in ${artists.nonNulls.toList()}';
  final yearUnreadable = format == 'flac' && after.year == null;
  final checks = <String?>[
    if (c.title != null) bad('title', c.title!.trim(), after.title),
    inArtists('artist', c.artist, artists),
    inArtists('albumArtist', c.albumArtist, names),
    if (c.album != null) bad('album', c.album!.trim(), after.album),
    if (c.year != null && !yearUnreadable) bad('year', c.year, after.year),
    if (c.trackNumber != null) bad('track', c.trackNumber, after.trackNumber),
    if (c.genre != null &&
        (after.genre == null || !c.genre!.contains(after.genre!)))
      'genre: "${after.genre}" instead of "${c.genre}"',
    // The audio and the cover must come out as they went in.
    if (c.discNumber != null) bad('disc', c.discNumber, after.discNumber),
    if (c.cover != null)
      (after.coverBytes?.isNotEmpty ?? false) ? null : 'cover: missing after write'
    else
      bad('cover', before.coverBytes?.length, after.coverBytes?.length),
    if (before.durationMs != null &&
        after.durationMs != null &&
        (before.durationMs! - after.durationMs!).abs() > 100)
      'duration changed',
    if (c.title == null) bad('title', before.title, after.title),
    if (c.album == null) bad('album', before.album, after.album),
    if (c.artist == null && c.albumArtist == null)
      bad('artist', before.artist, after.artist),
  ];
  return checks.nonNulls.firstOrNull;
}
