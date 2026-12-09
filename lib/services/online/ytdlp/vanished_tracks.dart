import '../../../core/text/song_key.dart';
import '../../../core/app_log.dart';
import '../../../core/artist_key.dart';
import '../../../core/import_row.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../data/repositories/track_kinds.dart' show kStreamKind;
import '../../../data/repositories/track_repository.dart';
import '../../../data/repositories/stream_key.dart';

import '../../../core/online/yt_types.dart';
import '../../../data/repositories/stream_row_repository.dart';
/// [e] says the video itself is gone for good (removed, private, account terminated). `unavailable` also
/// covers passing or personal causes (session limit, geo-block, members-only, age gate): never a reason to replace.
bool isVideoGone(Object e) {
  if (e is! YtException || e.kind != YtErrorKind.unavailable) return false;
  final t = (e.detail ?? '').toLowerCase();
  if (t.contains('try again later') || t.contains('your country') || t.contains('members-only') ||
      t.contains('join this channel') || t.contains('confirm your age')) {
    return false;
  }
  return t.contains('video unavailable') || t.contains('private video') || t.contains('has been removed') ||
      t.contains('terminated') || t.contains('no longer available');
}

/// A saved stream row whose video YouTube no longer has (R-242, D-588): searches the same song
/// again and, only when title, artist and duration (±[toleranceMs]) agree, moves the SAME row to
/// the new key. Otherwise it only logs. [search] runs under the shared YouTube Music budget.
class VanishedTracks {
  VanishedTracks({required this.tracks, required this.streamRows, required this.search, required this.log, this.hasFile, this.onShadowMerged});

  static const toleranceMs = 2000;

  final TrackRepository tracks;
  final StreamRowRepository streamRows;

  /// The best candidate for [row], or null (the app wires `searchRow` under `budgetedYtm`).
  final Future<YtResult?> Function(ImportRow row) search;

  /// One Registro line: [to] is the replacement, null when none was accepted.
  final Future<void> Function(Track row, YtResult? to) log;

  /// Whether the replacement [key] is already a downloaded file (then no second row is made).
  final Future<bool> Function(String key)? hasFile;

  /// A shadow row at the new key was merged into the moved row (shadow, kept): queues follow.
  final void Function(int shadowId, int keepId)? onShadowMerged;

  final _busy = <int>{};
  final _tried = <int>{}; // one search and one entry per row per session

  /// True when the row moved. Never throws.
  Future<bool> handle(Track t) async {
    if (t.kind != kStreamKind || !t.saved || _tried.contains(t.id) || !_busy.add(t.id)) return false;
    var done = false;
    try {
      final row = await tracks.getById(t.id);
      final oldKey = row == null || !row.saved ? null : keyOfStreamPath(row.path);
      if (row == null || oldKey == null || row.kind != kStreamKind) return false;
      final artist = row.artist ?? '';
      final want = ImportRow(
        index: 0,
        title: row.title,
        artists: [if (artist.isNotEmpty) artist.split(', ').first],
        durationMs: row.durationMs > 0 ? row.durationMs : null,
      );
      final found = await search(want);
      // The old video came back as the best match: it is not gone after all, nothing to log.
      if (found?.indexKey == oldKey) {
        done = true;
        return false;
      }
      final ok = found != null && _same(row, found) && !(await hasFile?.call(found.indexKey) ?? false);
      final moved = ok && await streamRows.rekeyStream(row.id, found.indexKey, onMerged: onShadowMerged);
      done = true;
      await log(row, moved ? found : null);
      return moved;
    } on Object catch (e, st) {
      AppLog.w('vanished track ${t.id}: replacement failed', e, st);
      return false;
    } finally {
      if (done) _tried.add(t.id);
      _busy.remove(t.id);
    }
  }

  static bool _same(Track row, YtResult c) {
    if (row.durationMs <= 0 || c.duration == null) return false;
    final first = (row.artist ?? '').split(', ').first;
    final cand = c.artists.isEmpty ? c.channel : c.artists.first;
    return songKey(row.title) == songKey(c.title) &&
        matchKey(first) == matchKey(cand) &&
        (row.durationMs - c.duration!.inMilliseconds).abs() <= toleranceMs;
  }
}
