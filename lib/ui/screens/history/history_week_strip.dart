import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../theme/tokens.dart';
import 'history_calendar.dart';

/// The seven days of the week of [day], starting on the language's first day of the week.
List<DateTime> weekOf(BuildContext context, DateTime day) {
  final back = (day.weekday % 7 - MaterialLocalizations.of(context).firstDayOfWeekIndex + 7) % 7;
  return [for (var i = 0; i < 7; i++) DateTime(day.year, day.month, day.day - back + i)];
}

String weekTitle(BuildContext context, DateTime day) {
  final format = DateFormat.MMMd(Localizations.localeOf(context).toString());
  final days = weekOf(context, day);
  return context.l10n.historyWeekRange(format.format(days.first), format.format(days.last));
}

/// What is left of the calendar once the list is scrolled: the week of the day on top.
class HistoryWeekStrip extends ConsumerWidget {
  const HistoryWeekStrip({
    super.key,
    required this.day,
    required this.today,
    required this.first,
    required this.selected,
    required this.titleHeight,
    required this.onDay,
    required this.onTitle,
    required this.onOpen,
  });

  final DateTime day, today;
  final DateTime? first, selected;
  final double titleHeight;
  final ValueChanged<DateTime> onDay;
  final VoidCallback onTitle, onOpen;

  static double heightOf(BuildContext context, double titleHeight) => titleHeight + CalendarSizes.cell(context);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = weekOf(context, day);
    // A week can cross two months: both are watched.
    final totals = {
      for (final month in {monthOf(days.first), monthOf(days.last)})
        ...?ref.watch(historyMonthProvider((y: month.year, m: month.month))).value,
    };
    final height = CalendarSizes.cell(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap2),
      child: Column(
        children: [
          CalendarTitle(
            title: weekTitle(context, day),
            height: titleHeight,
            onTap: onTitle,
            actions: [
              IconButton(
                tooltip: context.l10n.historyOpenCalendar,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                onPressed: onOpen,
              ),
            ],
          ),
          Row(
            children: [
              for (final d in days)
                Expanded(
                  child: DayCell(
                    day: d,
                    plays: totals[d]?.plays ?? 0,
                    today: d == today,
                    selected: d == selected,
                    enabled: !d.isAfter(today) && first != null && !monthOf(d).isBefore(monthOf(first!)),
                    height: height,
                    onTap: () => onDay(d),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
