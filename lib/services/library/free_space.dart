import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart' show kMusicKind;
import '../../data/repositories/track_repository.dart';
import '../online/ytdlp/download_index.dart';
import 'duplicate_cleanup.dart' show FileDeleter;
import '../../data/repositories/stream_row_repository.dart';

/// A file the app downloaded itself ([key] = `<source>:<id>` in the download index): the only kind
/// «Libera spazio» may offer (a file the app did not download is never touched).
class FreeSpaceCandidate {
  const FreeSpaceCandidate(this.track, this.key, this.stale);
  final Track track;
  final String key;

  /// Not played for 90 days (or never).
  final bool stale;
  int get sizeBytes => track.sizeBytes;
}

class FreeSpaceReport {
  const FreeSpaceReport({required this.freedIds, required this.failedIds, required this.freedBytes});
  final List<int> freedIds;

  /// File still on disk: the row was put back as it was.
  final List<int> failedIds;
  final int freedBytes;
}

/// «Libera spazio» (D-581): a downloaded track goes back to being a saved stream row (same id, so
/// playlists, plays, favourite and lyrics stay) and its file is deleted.
class FreeSpaceService {
  FreeSpaceService({
    required this.tracks,
    required this.streamRows,
    required this.index,
    FileDeleter? deleter,
    this.platform,
    this.playingIds,
    this.activeKeys,
    this.scanRunning,
    this.onFreed,
    this.onShadowMerged,
    int Function()? nowMs,
  }) : _deleter = deleter ?? _deleteFile,
       _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final TrackRepository tracks;
  final StreamRowRepository streamRows;
  final DownloadIndex index;
  final FileDeleter _deleter;

  /// Android: for files plain deletion is refused (returns the paths that are gone).
  final Future<List<String>> Function(List<String> paths)? platform;

  /// Ids of the tracks being played: never offered, never converted (the player holds their file path).
  final Set<int> Function()? playingIds;

  /// Keys with a download queued or running: never freed (the download would write the file back).
  final Set<String> Function()? activeKeys;

  /// A scan running could insert a row at a path being freed: [freeSpace] waits (frees nothing).
  final bool Function()? scanRunning;

  /// A shadow row was merged into the demoted row: queues and online entries follow (shadow, kept).
  final void Function(int shadowId, int keepId)? onShadowMerged;

  /// Called after files were freed (the player drops what it prepared from them).
  final void Function()? onFreed;
  final int Function() _nowMs;

  static Future<void> _deleteFile(String path) => File(path).delete();
  static const _staleMs = 90 * 24 * 3600 * 1000;

  /// File rows downloaded by the app and still on disk: unplayed for 90 days first, then the biggest.
  Future<List<FreeSpaceCandidate>> freeSpaceCandidates() async {
    final limit = _nowMs() - _staleMs;
    await index.pruneGone();
    final playing = playingIds?.call() ?? const <int>{};
    final active = activeKeys?.call() ?? const <String>{};
    final out = <FreeSpaceCandidate>[];
    final seen = <int>{};
    for (final e in index.entries) {
      final t = await tracks.byPath(e.value);
      // Only the very file the app downloaded (size and mtime as at download time): a file the user put at
      // the same path later is not ours (D-598).
      if (t == null || t.kind != kMusicKind || playing.contains(t.id) || active.contains(e.key) || !await index.signatureMatches(e.key, e.value)) continue;
      if (!seen.add(t.id)) continue;
      out.add(FreeSpaceCandidate(t, e.key, (t.lastPlayedAt ?? 0) < limit));
    }
    out.sort((a, b) {
      if (a.stale != b.stale) return a.stale ? -1 : 1;
      return b.sizeBytes.compareTo(a.sizeBytes);
    });
    return out;
  }

  /// A downloaded file of [wanted] deleted outside the app: nothing to delete, the row just goes back to
  /// being a stream (the candidates never list it).
  Future<List<int>> _forgetGone(Set<int> wanted) async {
    final active = activeKeys?.call() ?? const <String>{};
    final out = <int>[];
    for (final e in index.entries.toList()) {
      // A missing folder is an unplugged card, not a deleted file (as `pruneGone`).
      if (active.contains(e.key) || await File(e.value).exists() || !await Directory(p.dirname(e.value)).exists()) continue;
      final t = await tracks.byPath(e.value);
      if (t == null || t.kind != kMusicKind || !wanted.contains(t.id)) continue;
      try {
        if (await streamRows.demoteToStream(t.id, e.key, onMerged: onShadowMerged) == null) continue;
        await index.removeByPath(e.value);
        out.add(t.id);
      } on Object catch (err, st) {
        AppLog.w('free space: gone file not forgotten: ${e.value}', err, st);
      }
    }
    return out;
  }

  /// Order, per track: 1. the row is demoted, 2. the file is deleted, 3. the download index forgets it.
  /// So there is never a row pointing to a missing file, nor a deleted file whose row still says
  /// «file». When the delete fails (after the platform dialog, if any) the row is put back as it was:
  /// the file and its row stay consistent and the failure is logged. Ids that are not candidates are ignored.
  Future<FreeSpaceReport> freeSpace(Iterable<int> ids) async {
    if (scanRunning?.call() ?? false) {
      AppLog.w('free space: a scan is running, nothing done');
      return const FreeSpaceReport(freedIds: [], failedIds: [], freedBytes: 0);
    }
    final wanted = ids.toSet();
    final gone = await _forgetGone(wanted);
    final todo = [for (final c in await freeSpaceCandidates()) if (wanted.contains(c.track.id)) c];
    final demoted = <FreeSpaceCandidate>[];
    final notDemoted = <int>[];
    for (final c in todo) {
      try {
        if (await streamRows.demoteToStream(c.track.id, c.key, onMerged: onShadowMerged) == null) continue;
      } on Object catch (e, st) {
        AppLog.w('free space: row not demoted: ${c.track.path}', e, st);
        notDemoted.add(c.track.id);
        continue;
      }
      demoted.add(c);
      try {
        await _deleter(c.track.path);
      } on Object catch (e, st) {
        AppLog.w('free space: delete failed: ${c.track.path}', e, st);
      }
    }
    final retry = [for (final c in demoted) if (await File(c.track.path).exists()) c.track.path];
    if (platform != null && retry.isNotEmpty) {
      try {
        await platform!(retry);
      } on Object catch (e, st) {
        AppLog.w('free space: platform delete failed', e, st);
      }
    }
    final freed = <FreeSpaceCandidate>[];
    final back = [...notDemoted];
    for (final c in demoted) {
      if (await File(c.track.path).exists()) {
        try {
          await streamRows.restoreRow(c.track);
        } on Object catch (e, st) {
          AppLog.w('free space: row not restored: ${c.track.path}', e, st);
        }
        back.add(c.track.id);
      } else {
        freed.add(c);
        await index.removeByPath(c.track.path);
      }
    }
    if (freed.isNotEmpty || gone.isNotEmpty) onFreed?.call();
    return FreeSpaceReport(
      freedIds: [...gone, for (final c in freed) c.track.id],
      failedIds: back,
      freedBytes: freed.fold(0, (s, c) => s + c.sizeBytes),
    );
  }
}
