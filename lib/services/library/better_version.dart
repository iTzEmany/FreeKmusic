import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/files/part_file.dart';
import '../../core/import_row.dart';
import '../../data/db/app_database.dart';
import '../../data/library/track_matcher.dart';
import '../online/ytdlp/youtube_service.dart';
import '../../core/online/yt_types.dart';
import '../tags/safe_tag_writer.dart' show SafeTagWriter;
import '../tags/tag_backups.dart' show FileStamp;
import '../../core/tags/tag_reader.dart';
import '../tags/tag_writer.dart';
import '../../core/clock.dart';
import 'app_trash.dart';
import '../../data/repositories/trim_policy.dart';

export 'app_trash.dart' show ReplaceCause, ReplaceResult;

/// A «TRUNCATED» file: the library one is more than this shorter than the online one (R-353).
const kTruncatedGapMs = 10000;

/// The downloaded better version of [track], waiting in `better/` for the
/// user's choice (the library is untouched until [BetterVersionService.replace]).
class BetterVersionCandidate {
  const BetterVersionCandidate({
    required this.track,
    required this.tempPath,
    required this.truncated,
    this.kbps,
    this.durationMs,
    this.format,
    this.onlineTitle,
  });

  /// The track as it was when searched (its old values).
  final Track track;
  final String tempPath;
  final int? kbps, durationMs;
  final String? format, onlineTitle;
  final bool truncated;

  int? get oldKbps => track.bitrateKbps;
  int get oldDurationMs => track.durationMs;
  String get oldFormat => track.format;
}

class BetterVersionException implements Exception {
  const BetterVersionException(this.cause, [this.detail]);
  final ReplaceCause cause;
  final String? detail;
  @override
  String toString() => 'BetterVersionException(${cause.name}, $detail)';
}

class BetterVersionService {
  BetterVersionService({
    required this.db,
    required this.youtube,
    required this.reader,
    required this.trash,
    required this.supportDir,
    required this.writeTagsEnabled,
    required this.writeTags,
    this.deleteOld,
    this.deleteFile,
    this.publishAs,
  });

  final AppDatabase db;
  final YoutubeService youtube;
  final TagReader reader;
  final AppTrash trash;
  final Future<String> Function() supportDir;
  final bool Function() writeTagsEnabled;

  /// Writes tags through `SafeTagWriter`; only asked when [writeTagsEnabled].
  final Future<FileStamp> Function(String path, TagChanges changes) writeTags;

  /// Android: asks the system dialog when a plain delete is refused (returns the paths gone).
  final Future<List<String>> Function(List<String> paths)? deleteOld;

  /// Replaceable in tests to force a refused delete.
  final Future<void> Function(String path)? deleteFile;

  /// Android: the new file is written through MediaStore (see [PublishAs]); null in tests and on desktop.
  final PublishAs? publishAs;

  /// A fresh folder of its own in `better/`: a failed or cancelled download is dropped with it.
  Future<Directory> _betterDir() async {
    final root = Directory(AppTrash.betterOf(await supportDir()));
    await root.create(recursive: true);
    return root.createTemp('dl-');
  }

  /// Drops a downloaded temp file (and its own folder), only inside `better/`.
  Future<void> _dropTemp(String tempPath) async {
    final bdir = AppTrash.betterOf(await supportDir());
    final parent = p.dirname(tempPath);
    await deleteInside([bdir], p.equals(p.normalize(parent), p.normalize(bdir)) ? tempPath : parent);
  }

  /// Finds the online version with the smart-search matcher, downloads the best
  /// audio into `better/` and reads its values. null: nothing matches well enough.
  Future<BetterVersionCandidate?> search(
    Track t, {
    CancelToken? cancel,
    void Function(DownloadProgress)? onProgress,
  }) async {
    final List<YtResult> found;
    try {
      found = await youtube.searchSongs('${t.artist ?? ''} ${t.title}'.trim());
    } on Object catch (e, st) {
      AppLog.w('better version: search failed', e, st);
      throw BetterVersionException(ReplaceCause.network, '$e');
    }
    final row = ImportRow(
      index: 0,
      title: t.title,
      artists: [if ((t.artist ?? '').isNotEmpty) t.artist!],
      album: t.album,
      durationMs: t.durationMs > 0 ? t.durationMs : null,
    );
    final best = decide(row, found).best;
    if (best == null) return null;
    return download(t, best.result, cancel: cancel, onProgress: onProgress);
  }

  /// Downloads [r] into `better/` (never a music folder) and compares it with [t].
  Future<BetterVersionCandidate> download(
    Track t,
    YtResult r, {
    CancelToken? cancel,
    void Function(DownloadProgress)? onProgress,
  }) async {
    final Directory dir;
    try {
      dir = await _betterDir();
    } on Object catch (e, st) {
      AppLog.w('better version: cannot prepare better/', e, st);
      throw BetterVersionException(ReplaceCause.io, '$e');
    }
    String? path;
    try {
      await for (final e in youtube.download(
        r,
        dir,
        cancel: cancel,
        options: const DownloadOptions(format: DownloadFormat.original),
      )) {
        onProgress?.call(e);
        path = e.path ?? path;
      }
    } on Object catch (e, st) {
      AppLog.w('better version: download failed', e, st);
      await deleteInside([p.dirname(dir.path)], dir.path); // no partial file stays
      throw BetterVersionException(ReplaceCause.network, '$e');
    }
    if (path == null || !await File(path).exists()) {
      await deleteInside([p.dirname(dir.path)], dir.path);
      throw const BetterVersionException(ReplaceCause.network, 'no file');
    }
    if (!p.isWithin(p.normalize(dir.path), p.normalize(path))) {
      await deleteInside([p.dirname(dir.path)], dir.path);
      throw const BetterVersionException(ReplaceCause.io, 'outside better/');
    }
    final TagInfo info;
    try {
      info = await reader.read(path, withCover: false);
    } on Object catch (e, st) {
      await deleteInside([p.dirname(dir.path)], dir.path);
      AppLog.w('better version: downloaded file unreadable', e, st);
      throw BetterVersionException(ReplaceCause.io, '$e');
    }
    final onlineMs = r.duration?.inMilliseconds ?? info.durationMs ?? 0;
    return BetterVersionCandidate(
      track: t,
      tempPath: path,
      kbps: info.bitrateKbps,
      durationMs: info.durationMs,
      format: SafeTagWriter.formatOf(path),
      onlineTitle: r.title,
      truncated: t.durationMs > 0 && onlineMs - t.durationMs > kTruncatedGapMs,
    );
  }

  /// «Scarta»: only the temporary file, only inside `better/`.
  Future<void> discard(BetterVersionCandidate c) => _dropTemp(c.tempPath);

  /// Order (R123): old file to the trash (size checked, meta last) -> new file
  /// next to the old -> the same row updated in one transaction -> old file
  /// deleted -> tags. A failure before the tags undoes everything done so far.
  Future<ReplaceResult> replace(BetterVersionCandidate c) async {
    final temp = File(c.tempPath);
    final bdir = AppTrash.betterOf(await supportDir());
    if (!p.isWithin(p.normalize(bdir), p.normalize(c.tempPath)) || !await temp.exists()) {
      return const ReplaceResult.error(ReplaceCause.io, 'no temp file');
    }
    final Track? t = await (db.select(db.tracks)..where((x) => x.id.equals(c.track.id))).getSingleOrNull();
    if (t == null || !await File(t.path).exists()) {
      return const ReplaceResult.error(ReplaceCause.io, 'no old file');
    }
    final oldPath = t.path;
    final ext = p.extension(c.tempPath);
    final newPath = p.setExtension(oldPath, ext.isEmpty ? p.extension(oldPath) : ext);
    // A case-insensitive file system (Windows) sees Song.MP3 and Song.mp3 as one file.
    final samePath = newPath == oldPath || (Platform.isWindows && newPath.toLowerCase() == oldPath.toLowerCase());
    if (!samePath && (await File(newPath).exists() || await _rowAt(newPath) != null)) {
      return const ReplaceResult.error(ReplaceCause.io, 'target exists');
    }

    AppTrashEntry? entry;
    var rowChanged = false;
    var newWritten = false;
    var oldGone = false;
    var trimDropped = false;
    try {
      entry = await trash.put(t);
      // Through MediaStore a file cannot be overwritten (it would be renamed «(1)»): the old one goes first.
      if (publishAs != null && samePath && await File(newPath).exists()) {
        if (!await _deleteOld(oldPath)) {
          await _undo(t, entry, newPath, samePath, false, newWritten: false);
          return const ReplaceResult.error(ReplaceCause.deleteRefused);
        }
        oldGone = true;
      }
      final published = await publishAs?.call(c.tempPath, newPath);
      if (published != null) {
        if (published != newPath) {
          await deleteMusicFile(published, deleteOld: deleteOld); // the clash copy is ours: it goes
          throw FileSystemException('MediaStore renamed the new file to $published', newPath);
        }
        newWritten = true;
      } else {
        final part = PartFile.at(newPath);
        await temp.copy(part.file.path);
        if (await part.file.length() != await temp.length()) throw const FileSystemException('size');
        await part.commit(); // same path: replaces the old file, which is in the trash
        newWritten = true;
      }
      final info = await reader.read(newPath, withCover: false);
      final stat = await File(newPath).stat();
      await db.transaction(() async {
        await (db.update(db.tracks)..where((x) => x.id.equals(t.id))).write(TracksCompanion(
          path: Value(newPath),
          format: Value(SafeTagWriter.formatOf(newPath)),
          bitrateKbps: Value(info.bitrateKbps),
          sizeBytes: Value(stat.size),
          mtimeMs: Value(stat.modified.millisecondsSinceEpoch),
          durationMs: Value(info.durationMs ?? t.durationMs),
          sampleRateHz: Value(info.sampleRateHz),
          bitDepth: Value(info.bitDepth),
          channels: Value(info.channels),
          sha256: const Value(null),
        ));
        final drop = TrimPolicy.onDurationChanged(t, info.durationMs ?? t.durationMs, nowMs());
        if (drop != null) await (db.update(db.tracks)..where((x) => x.id.equals(t.id))).write(drop);
        trimDropped = drop != null;
      });
      rowChanged = true;
      if (!samePath && !await _deleteOld(oldPath)) {
        await _undo(t, entry, newPath, samePath, rowChanged);
        return const ReplaceResult.error(ReplaceCause.deleteRefused);
      }
    } on Object catch (e, st) {
      AppLog.w('replace failed, undoing', e, st);
      if (entry != null) {
        await _undo(t, entry, newPath, samePath, rowChanged, newWritten: newWritten, oldGone: oldGone);
      }
      return ReplaceResult.error(ReplaceCause.io, '$e');
    }
    await _dropTemp(c.tempPath);
    await _writeTags(t.id, newPath);
    return ReplaceResult.ok(trimDropped: trimDropped);
  }

  Future<Track?> _rowAt(String path) =>
      (db.select(db.tracks)..where((x) => x.path.equals(path))).getSingleOrNull();

  Future<bool> _deleteOld(String path) {
    return deleteMusicFile(path, deleteFile: deleteFile, deleteOld: deleteOld);
  }

  /// Back to the start: the old row values, the old file (from the trash when
  /// the new one took its place), no new file, no trash entry.
  Future<void> _undo(Track t, AppTrashEntry entry, String newPath, bool samePath, bool rowChanged,
      {bool newWritten = true, bool oldGone = false}) async {
    try {
      if (rowChanged) {
        await (db.update(db.tracks)..where((x) => x.id.equals(t.id))).write(TracksCompanion(
          path: Value(t.path),
          format: Value(t.format),
          bitrateKbps: Value(t.bitrateKbps),
          sizeBytes: Value(t.sizeBytes),
          mtimeMs: Value(t.mtimeMs),
          durationMs: Value(t.durationMs),
          sampleRateHz: Value(t.sampleRateHz),
          bitDepth: Value(t.bitDepth),
          channels: Value(t.channels),
          sha256: Value(t.sha256),
          trimStartMs: Value(t.trimStartMs),
          trimEndMs: Value(t.trimEndMs),
          trimUpdatedAt: Value(t.trimUpdatedAt),
        ));
      }
      if (samePath) {
        if (publishAs != null) {
          // The new file goes, the old one is written back from the trash (no overwrite through MediaStore).
          if (newWritten && await File(newPath).exists()) await deleteMusicFile(newPath, deleteOld: deleteOld);
          if ((newWritten || oldGone) && !await File(t.path).exists()) await publishAs!(entry.file, t.path);
        } else if (newWritten) {
          await File(entry.file).copy(t.path);
        }
      } else {
        // Only the file this run made, next to the old one (a published one is the app's: plain delete, else the dialog).
        if (newWritten && await File(newPath).exists() && !await deleteMusicFile(newPath, deleteOld: deleteOld)) {
          AppLog.e('replace undo: the new file stays at $newPath');
        }
      }
      await PartFile.at(newPath).abort();
      await trash.remove(entry);
    } on Object catch (e, st) {
      AppLog.e('replace undo failed: the old file stays in ${entry.dir}', e, st);
    }
  }

  Future<void> _writeTags(int id, String path) async {
    if (!writeTagsEnabled()) return;
    try {
      final t = await (db.select(db.tracks)..where((x) => x.id.equals(id))).getSingle();
      String? n(String? s) => (s == null || s.trim().isEmpty) ? null : s;
      final stamp = await writeTags(
        path,
        TagChanges(
          title: n(t.title),
          artist: n(t.artist),
          album: n(t.album),
          albumArtist: n(t.albumArtist),
          year: t.year,
          genre: n(t.genre),
          trackNumber: t.trackNumber,
          discNumber: t.discNumber,
        ),
      );
      await (db.update(db.tracks)..where((x) => x.id.equals(id))).write(TracksCompanion(
        sizeBytes: Value(stamp.sizeBytes),
        mtimeMs: Value(stamp.mtimeMs),
        sha256: const Value(null),
      ));
    } on Object catch (e, st) {
      AppLog.w('better version: tags not written (the new file stands)', e, st);
    }
  }
}
