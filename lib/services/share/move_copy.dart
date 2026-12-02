import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/text_utils.dart';
import '../library/app_trash.dart' show PublishAs;
import '../memory/disk_space.dart';
import '../stream/stream_cache.dart' show StreamCache;
import 'move_manifest.dart';

enum MoveSkip { unreadable, hashMismatch, noSpace, writeFailed, cancelled }

/// One file's outcome: [skip] null = copied to [dest] (the real path, after any publishing).
class MoveFileResult {
  const MoveFileResult(this.n, {this.dest, this.skip, this.note});

  final int n;
  final String? dest;
  final MoveSkip? skip;

  /// Why it was skipped, or that its name was changed (R11, R135).
  final String? note;
}

class MoveCopyResult {
  const MoveCopyResult({
    this.files = const [],
    this.needed,
    this.free,
    this.cancelled = false,
  });

  final List<MoveFileResult> files;

  /// Set when the up-front check failed (R-371): nothing was copied.
  final int? needed, free;
  final bool cancelled;

  bool get insufficientSpace => needed != null;
  Iterable<MoveFileResult> get copied => files.where((f) => f.skip == null);
  Iterable<MoveFileResult> get skipped => files.where((f) => f.skip != null);
}

class MoveCancel {
  bool cancelled = false;
}

typedef MoveProgress = void Function(
  int doneBytes,
  int totalBytes,
  MoveFile current,
);

/// Series copy of a move's files from the old device (the transport is passed as functions, see
/// `MoveClient.sha` and `MoveClient.openFile`). No resume journal here (phase 180).
class MoveCopy {
  MoveCopy({
    required this.sha,
    required this.openFile,
    required this.musicRoot,
    required this.podcastsDir,
    this.freeSpace = _freeOf,
    this.publishAs,
    this.workDir,
    this.margin = StreamCache.freeMargin,
  });

  final Future<String> Function(int n) sha;
  final Stream<List<int>> Function(int n) openFile;
  final String musicRoot, podcastsDir;

  /// Free bytes where a folder lives; null = unknown (no check).
  final Future<int?> Function(String dir) freeSpace;

  /// Android with MediaStore (`publishesToMediaStore`): the `.part` lives in [workDir] and is published at the end.
  final PublishAs? publishAs;
  final String? workDir;
  final int margin;

  static Future<int?> _freeOf(String dir) async =>
      (await diskSpaceOf(dir))?.freeBytes;

  /// Old folder path (a manifest entry) → new folder path, for the folders that hold files.
  /// One music folder → [musicRoot]; several → a subfolder each, named after the old one's last
  /// segment (duplicates get « (2)»…); the podcasts folder → [podcastsDir].
  static Map<String, String> plan(
    MoveManifest m, {
    required String musicRoot,
    required String podcastsDir,
  }) {
    final music = {
      for (final f in m.files)
        if (!f.podcast) f.folder,
    }.toList()..sort();
    final map = <String, String>{};
    final used = <String>{};
    for (final i in music) {
      if (music.length == 1) {
        map[m.folders[i]] = musicRoot;
        continue;
      }
      final segs = m.folders[i]
          .split(RegExp(r'[\\/]'))
          .where((s) => s.isNotEmpty);
      final base = segs.isEmpty ? 'Music' : segs.last;
      var name = base;
      for (var k = 2; !used.add(name.toLowerCase()); k++) {
        name = '$base ($k)';
      }
      map[m.folders[i]] = p.join(musicRoot, name);
    }
    for (final f in m.files.where((f) => f.podcast)) {
      map[m.folders[f.folder]] = podcastsDir;
    }
    return map;
  }

  /// Copies every file of [m]. A file that cannot be read or fails its hash is skipped with the reason.
  Future<MoveCopyResult> run(
    MoveManifest m, {
    MoveProgress? onProgress,
    MoveCancel? cancel,
  }) async {
    final map = plan(m, musicRoot: musicRoot, podcastsDir: podcastsDir);
    final total = m.totalBytes;
    final free = await freeSpace(musicRoot);
    if (free != null && free < total + margin) {
      return MoveCopyResult(needed: total + margin, free: free);
    }
    final out = <MoveFileResult>[];
    var done = 0;
    var stop = false;
    var stopSkip = MoveSkip.cancelled;
    for (final f in m.files) {
      if (!stop && cancel?.cancelled == true) stop = true;
      if (!stop) {
        final room = await freeSpace(f.podcast ? podcastsDir : musicRoot);
        if (room != null && room < f.size + margin) {
          stop = true;
          stopSkip = MoveSkip.noSpace;
        }
      }
      if (stop) {
        out.add(
          MoveFileResult(
            f.n,
            skip: stopSkip,
            note: stopSkip == MoveSkip.noSpace ? 'no space left' : 'cancelled',
          ),
        );
        continue;
      }
      final dir = map[m.folders[f.folder]]!;
      final r = await _copyOne(
        f,
        dir,
        (b) => onProgress?.call(done + b, total, f),
        cancel,
      );
      if (r.skip == MoveSkip.cancelled) stop = true;
      done += f.size;
      out.add(r);
    }
    return MoveCopyResult(files: out, cancelled: cancel?.cancelled == true);
  }

  Future<MoveFileResult> _copyOne(
    MoveFile f,
    String dir,
    void Function(int) progress,
    MoveCancel? cancel,
  ) async {
    final segs = p.posix.split(f.relPath);
    var dest = p.joinAll([dir, ...segs]);
    String? note;
    for (var attempt = 0; attempt < 2; attempt++) {
      final through = publishAs != null && workDir != null;
      final part = through ? p.join(workDir!, '${f.n}.part') : '$dest.part';
      try {
        await File(part).parent.create(recursive: true);
        final sink = File(part).openWrite();
        final digest = _Sink();
        final hasher = sha256.startChunkedConversion(digest);
        var got = 0;
        try {
          await for (final chunk in openFile(f.n)) {
            if (cancel?.cancelled == true) throw const _Cancelled();
            sink.add(chunk);
            hasher.add(chunk);
            got += chunk.length;
            progress(got);
          }
          hasher.close();
          await sink.flush();
        } finally {
          await sink.close();
        }
        final remote = await sha(f.n);
        if (digest.value.toString() != remote.toLowerCase()) {
          await _drop(part);
          return MoveFileResult(
            f.n,
            skip: MoveSkip.hashMismatch,
            note: 'hash differs after the transfer',
          );
        }
        if (await File(dest).exists()) dest = _free(dest);
        final published = through ? await publishAs!(part, dest) : null;
        if (published != null) {
          await _drop(part);
          return MoveFileResult(f.n, dest: published, note: note);
        }
        await File(dest).parent.create(recursive: true);
        await File(part).rename(dest);
        return MoveFileResult(f.n, dest: dest, note: note);
      } on _Cancelled {
        await _drop(through ? p.join(workDir!, '${f.n}.part') : '$dest.part');
        return MoveFileResult(f.n, skip: MoveSkip.cancelled, note: 'cancelled');
      } on FileSystemException catch (e, st) {
        await _drop(through ? p.join(workDir!, '${f.n}.part') : '$dest.part');
        final clean = p.joinAll([dir, ...segs.map(sanitizeFileName)]);
        if (attempt == 0 && clean != dest) {
          // R11, R135: the name is changed only because the file system refused it.
          AppLog.w(
            'move: ${f.relPath} refused, trying a sanitized name',
            e,
            st,
          );
          note = 'renamed: the file system refused the name';
          dest = clean;
          continue;
        }
        return MoveFileResult(f.n, skip: MoveSkip.writeFailed, note: e.message);
      } on Object catch (e, st) {
        await _drop(through ? p.join(workDir!, '${f.n}.part') : '$dest.part');
        AppLog.w('move: ${f.relPath} not read from the old device', e, st);
        return MoveFileResult(f.n, skip: MoveSkip.unreadable, note: '$e');
      }
    }
    return MoveFileResult(f.n, skip: MoveSkip.writeFailed);
  }

  static String _free(String path) {
    final stem = p.withoutExtension(path), ext = p.extension(path);
    for (var k = 2; ; k++) {
      final c = '$stem ($k)$ext';
      if (!File(c).existsSync()) return c;
    }
  }

  static Future<void> _drop(String part) async {
    try {
      final f = File(part);
      if (await f.exists()) await f.delete();
    } on FileSystemException catch (e, st) {
      AppLog.w('move: partial file not removed: $part', e, st);
    }
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}

class _Sink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest d) => value = d;
  @override
  void close() {}
}
