import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

/// «512 B», «842 KB», «12,4 MB», «1,5 GB»: the decimal separator follows
/// [locale]; one decimal digit under 100, none above («128 GB»).
String formatBytes(int bytes, [String? locale]) {
  String num(double v) => NumberFormat(v >= 99.95 ? '0' : '0.0', locale).format(v);
  if (bytes < 1024) return '$bytes B';
  // The unit is picked after rounding: 1048575 B reads «1,0 MB», not «1024 KB».
  if ((bytes / 1024).round() < 1024) return '${(bytes / 1024).round()} KB';
  if (bytes / 1048576 < 1023.95) return '${num(bytes / 1048576)} MB';
  return '${num(bytes / 1073741824)} GB';
}

String formatDuration(int ms) {
  if (ms <= 0) return '0:00';
  final total = ms ~/ 1000;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
  return '$m:$ss';
}

/// Listening time: «3 h 20 min», or «45 min» under an hour.
String formatListened(AppLocalizations l, int ms) {
  final minutes = (ms / 60000).round();
  if (minutes < 60) return l.durationMinutes(minutes);
  return l.statsHoursMinutes(minutes ~/ 60, minutes % 60);
}

/// «52 ascolti, 1 h 4 min»: how every ranking says how much something was heard.
String playsAndTime(AppLocalizations l, int plays, int ms) =>
    '${l.statsPlays(plays)}, ${formatListened(l, ms)}';

/// «circa 18 min», «circa 2 h 10 min», «meno di 1 min».
String etaLabel(AppLocalizations l, Duration d) {
  final minutes = (d.inSeconds / 60).round();
  if (minutes < 1) return l.etaLessThanMinute;
  if (minutes >= 60) return l.etaHours(minutes ~/ 60, minutes % 60);
  return l.etaMinutes(minutes);
}
