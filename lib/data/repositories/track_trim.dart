import '../db/app_database.dart';

/// Shortest played part a trim may leave (R-384).
const kMinPlayedMs = 5000;

/// Upper bound of a point on a file of unknown length: nothing received may reach past a day.
const kMaxTrimMs = 24 * 3600 * 1000;

/// Why a trim was refused (R-384); null from [checkTrim] = accepted.
enum TrimError { negative, pastEnd, tooShort, episode, notFound }

/// Length of the part that plays (D-1064): the trimmed window, or the whole file when there is no trim.
int playedDurationMs(Track t) {
  final d = (t.trimEndMs ?? t.durationMs) - (t.trimStartMs ?? 0);
  return d < 0 ? 0 : d;
}

/// Checks [start]/[end] (null = file start / file end) against a file of [durationMs] (0 = unknown: [kMaxTrimMs] is the bound).
TrimError? checkTrim(int? start, int? end, int durationMs) {
  if ((start ?? 0) < 0 || (end ?? 0) < 0) return TrimError.negative;
  final limit = durationMs > 0 ? durationMs : kMaxTrimMs;
  if ((end ?? 0) > limit || (start ?? 0) > limit) return TrimError.pastEnd;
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
