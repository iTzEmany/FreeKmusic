import '../../core/app_log.dart';
import '../../core/clock.dart';
import '../db/tables.dart' show kTombstoneMaxFuture;

/// A track's trim as saved in a backup: [startMs]/[endMs] null = file start/end, both null = the trim was removed at
/// [updatedAt]; the date decides the merge (D-1077 pattern).
class TrackTrimData {
  const TrackTrimData({this.startMs, this.endMs, required this.updatedAt});

  final int? startMs, endMs;
  final int updatedAt;

  Map<String, Object?> toJson() => {if (startMs != null) 'startMs': startMs, if (endMs != null) 'endMs': endMs, 'updatedAt': updatedAt};

  /// A missing or wrong date reads as 0: older than any, so it only fills a track never trimmed here. Null (the entry
  /// is dropped, logged): not a map, or a point present but not a finite number (it would read as a removal).
  static TrackTrimData? tryParse(Object? j) {
    if (j == null) return null;
    if (j is! Map) {
      AppLog.w('backup: trim is not a map, skipped');
      return null;
    }
    final s = j['startMs'], e = j['endMs'];
    if ((s != null && finiteInt(s) == null) || (e != null && finiteInt(e) == null)) {
      AppLog.w('backup: malformed trim point skipped');
      return null;
    }
    return TrackTrimData(startMs: finiteInt(s), endMs: finiteInt(e), updatedAt: sanePastDate(j['updatedAt']) ?? 0);
  }
}

/// A date from outside (epoch ms) as an int; null when it is not a finite number, is <= 0 or is more than
/// [kTombstoneMaxFuture] ahead (a wrong clock must not win every comparison).
int? sanePastDate(Object? v) {
  final at = finiteInt(v);
  return at == null || at <= 0 || at > nowMs() + kTombstoneMaxFuture.inMilliseconds ? null : at;
}

/// A finite number from outside as an int, else null.
int? finiteInt(Object? v) => v is num && v.isFinite ? v.toInt() : null;
