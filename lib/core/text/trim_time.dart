import 'format_utils.dart';

final _time = RegExp(r'^(?:(\d{1,2}):)?(\d{1,3}):(\d{2})(?:[.,](\d))?$');

/// «m:ss», «mm:ss» or «h:mm:ss», tenths optional («3:50.5»), to milliseconds; null when it is not a time (R-383).
/// Seconds (and minutes under an hour) go up to 59.
int? parseTrimTime(String text) {
  final m = _time.firstMatch(text.trim());
  if (m == null) return null;
  final h = int.tryParse(m[1] ?? '0')!;
  final min = int.parse(m[2]!), s = int.parse(m[3]!);
  if (s > 59 || (m[1] != null && min > 59)) return null;
  return ((h * 60 + min) * 60 + s) * 1000 + int.parse(m[4] ?? '0') * 100;
}

/// [ms] as the field shows it: `formatDuration`, plus a tenth when there is one.
String formatTrimTime(int ms) {
  final t = (ms % 1000) ~/ 100;
  return t == 0 ? formatDuration(ms) : '${formatDuration(ms)}.$t';
}
