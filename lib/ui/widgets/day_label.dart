import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

/// The title of a day in Registro and Cronologia: «Oggi», «Ieri» or the date (with the year when it is not this one).
String dayLabel(AppLocalizations l, String locale, DateTime day, DateTime now) {
  if (DateTime(day.year, day.month, day.day) == DateTime(now.year, now.month, now.day)) return l.historyToday;
  if (DateTime(day.year, day.month, day.day) == DateTime(now.year, now.month, now.day - 1)) return l.historyYesterday;
  final format = day.year == now.year ? DateFormat.MMMMEEEEd(locale) : DateFormat.yMMMMEEEEd(locale);
  return capitalized(format.format(day));
}

String capitalized(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
