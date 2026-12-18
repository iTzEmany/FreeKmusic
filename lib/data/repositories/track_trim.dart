import '../db/app_database.dart';

/// Shortest played part a trim may leave (R-384).
const kMinPlayedMs = 5000;

/// Why a trim was refused (R-384); null from [checkTrim] = accepted.
enum TrimError { negative, pastEnd, tooShort, episode, notFound }

/// Length of the part that plays (D-1064): the trimmed window, or the whole file when there is no trim.
int playedDurationMs(Track t) {
  final d = (t.trimEndMs ?? t.durationMs) - (t.trimStartMs ?? 0);
  return d < 0 ? 0 : d;
}

/// Checks [start]/[end] (null = file start / file end) against a file of [durationMs] (0 = unknown: no upper bound).
TrimError? checkTrim(int? start, int? end, int durationMs) {
  if ((start ?? 0) < 0 || (end ?? 0) < 0) return TrimError.negative;
  if (durationMs > 0 && ((end ?? 0) > durationMs || (start ?? 0) > durationMs)) return TrimError.pastEnd;
  final last = end ?? (durationMs > 0 ? durationMs : null);
  if (last != null && last - (start ?? 0) < kMinPlayedMs) return TrimError.tooShort;
  return null;
}

/// SQL twin of [playedDurationMs] (D-1064): rules, sorting and totals by duration use this one expression.
/// [alias] is the table alias in the query, when it has one.
String playedDurationSql([String? alias]) {
  final a = alias == null ? '' : '$alias.';
  return 'MAX(0, COALESCE(${a}trim_end_ms, ${a}duration_ms) - COALESCE(${a}trim_start_ms, 0))';
}
