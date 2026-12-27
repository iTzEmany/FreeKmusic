import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/history_queries.dart' show DayTotal;
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';

/// Heat of a day: none, 1-8, 9-14, 15-20, over 20.
int heatLevel(int plays) => plays == 0 ? 0 : plays <= 8 ? 1 : plays <= 14 ? 2 : plays <= 20 ? 3 : 4;

String capitalized(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

DateTime monthOf(DateTime d) => DateTime(d.year, d.month);

/// Heights of the calendar's parts, so that the collapsing header knows them before it lays them out.
abstract final class CalendarSizes {
  static double cell(BuildContext context) =>
      math.max(CcDims.gap48, MediaQuery.textScalerOf(context).scale(14) * 1.4 + CcDims.gap20);

  static double weekdays(BuildContext context) => MediaQuery.textScalerOf(context).scale(12) * 1.5 + CcDims.gap4;

  /// The title row in [width]: [title] takes two lines rather than being cut.
  static double title(BuildContext context, double width, String title, {int buttons = 2}) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: Theme.of(context).textTheme.titleMedium),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: math.max(0, width - buttons * CcDims.gap48 - CcDims.gap48));
    final height = painter.height;
    painter.dispose();
    return math.max(CcDims.gap48, height + CcDims.gap8);
  }
}

/// «Dicembre 2026 ⌄» (opens «Vai a un mese») and the buttons at its side.
class CalendarTitle extends StatelessWidget {
  const CalendarTitle({super.key, required this.title, required this.height, required this.onTap, required this.actions});

  final String title;
  final double height;
  final VoidCallback onTap;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: '$title, ${context.l10n.historyGoToMonth}',
            excludeSemantics: true,
            onTap: onTap,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(CcDims.rGrid),
              child: Padding(
                padding: const EdgeInsets.only(left: CcDims.gap12),
                child: Row(
                  children: [
                    Flexible(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
                    const Icon(Icons.expand_more_rounded),
                  ],
                ),
              ),
            ),
          ),
        ),
        for (final action in actions) Center(child: action),
      ],
    ),
  );
}

/// One day: the fill and the dots say how much was heard, today is underlined, the chosen one outlined.
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.day,
    required this.plays,
    required this.today,
    required this.selected,
    required this.enabled,
    required this.height,
    required this.onTap,
    this.focusNode,
  });

  final DateTime day;
  final FocusNode? focusNode;
  final int plays;
  final bool today, selected, enabled;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final level = enabled ? heatLevel(plays) : 0;
    final heat = level == 0 ? null : cc.heat(level);
    final color = heat?.text ?? (enabled ? cc.text : cc.textFaint);
    final radius = BorderRadius.circular(CcDims.rGrid);
    return Semantics(
      button: true,
      enabled: enabled,
      label: [
        DateFormat.MMMMEEEEd(Localizations.localeOf(context).toString()).format(day),
        plays == 0 || !enabled ? l.historyNoListens.toLowerCase() : l.statsPlays(plays),
        if (selected) l.historyDaySelected,
      ].join(', '),
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(CcDims.gap2),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: heat?.fill,
                    borderRadius: radius,
                    border: selected ? Border.all(color: cc.text, width: CcDims.gap2) : null,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  focusNode: focusNode,
                  onTap: enabled ? onTap : null,
                  borderRadius: radius,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${day.day}',
                        maxLines: 1,
                        softWrap: false,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: color,
                          decoration: today ? TextDecoration.underline : null,
                          decorationColor: color,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: CcDims.gap2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: CcDims.gap2,
                        children: [
                          for (var i = 1; i <= 4; i++)
                            SizedBox.square(
                              dimension: CcDims.gap4,
                              child: enabled
                                  ? ColoredBox(color: color.withValues(alpha: i <= level ? 1 : 0.25))
                                  : null,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The month: title, arrows, seven columns from the language's first day of the week. PageUp and PageDown
/// change the month; arrows and Enter are the framework's.
class HistoryCalendar extends StatefulWidget {
  const HistoryCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.first,
    required this.totals,
    required this.selected,
    required this.titleHeight,
    required this.onDay,
    required this.onMonth,
    required this.onTitle,
  });

  final DateTime month, today;

  /// The oldest listen: no month before its own.
  final DateTime? first;
  final Map<DateTime, DayTotal> totals;
  final DateTime? selected;
  final double titleHeight;
  final ValueChanged<DateTime> onDay, onMonth;
  final VoidCallback onTitle;

  static String titleOf(BuildContext context, DateTime month) =>
      capitalized(DateFormat.yMMMM(Localizations.localeOf(context).toString()).format(month));

  static int _offset(BuildContext context, DateTime month) =>
      (month.weekday % 7 - MaterialLocalizations.of(context).firstDayOfWeekIndex + 7) % 7;

  static int _weeks(BuildContext context, DateTime month) =>
      ((_offset(context, month) + DateTime(month.year, month.month + 1, 0).day) / 7).ceil();

  static double heightOf(BuildContext context, DateTime month, double titleHeight) =>
      titleHeight + CalendarSizes.weekdays(context) + _weeks(context, month) * CalendarSizes.cell(context);

  @override
  State<HistoryCalendar> createState() => _HistoryCalendarState();
}

class _HistoryCalendarState extends State<HistoryCalendar> {
  /// One per day number: a month change keeps the keyboard on the same day.
  final _nodes = List.generate(31, (_) => FocusNode());

  @override
  void didUpdateWidget(HistoryCalendar old) {
    super.didUpdateWidget(old);
    if (old.month == widget.month) return;
    final focused = _nodes.indexWhere((n) => n.hasPrimaryFocus);
    if (focused < 0) return;
    final month = widget.month, today = widget.today;
    // The last day that can be picked, when the month is shorter or not over.
    final last = month == monthOf(today) ? today.day : DateTime(month.year, month.month + 1, 0).day;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nodes[math.min(focused, last - 1)].requestFocus();
    });
  }

  @override
  void dispose() {
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final material = MaterialLocalizations.of(context);
    final HistoryCalendar(:month, :today, :first, :titleHeight, :onMonth, :onTitle) = widget;
    final offset = HistoryCalendar._offset(context, month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final cell = CalendarSizes.cell(context);
    final back = first != null && month.isAfter(monthOf(first));
    final forward = month.isBefore(monthOf(today));
    void previous() {
      if (back) onMonth(DateTime(month.year, month.month - 1));
    }

    void next() {
      if (forward) onMonth(DateTime(month.year, month.month + 1));
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.pageUp): previous,
        const SingleActivator(LogicalKeyboardKey.pageDown): next,
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CalendarTitle(
              title: HistoryCalendar.titleOf(context, month),
              height: titleHeight,
              onTap: onTitle,
              actions: [
                IconButton(
                  tooltip: l.historyPrevMonth,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: back ? previous : null,
                ),
                IconButton(
                  tooltip: l.historyNextMonth,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: forward ? next : null,
                ),
              ],
            ),
            SizedBox(
              height: CalendarSizes.weekdays(context),
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Text(
                          material.narrowWeekdays[(material.firstDayOfWeekIndex + i) % 7],
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            for (var week = 0; week < HistoryCalendar._weeks(context, month); week++)
              Row(
                children: [
                  for (var slot = week * 7; slot < week * 7 + 7; slot++)
                    Expanded(child: _cell(slot - offset + 1, days, cell)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _cell(int number, int days, double height) {
    if (number < 1 || number > days) return SizedBox(height: height);
    final HistoryCalendar(:month, :today, :totals, :selected, :onDay) = widget;
    final day = DateTime(month.year, month.month, number);
    return DayCell(
      key: ValueKey('day-$number'),
      day: day,
      plays: totals[day]?.plays ?? 0,
      today: day == today,
      selected: day == selected,
      enabled: !day.isAfter(today),
      height: height,
      focusNode: _nodes[number - 1],
      onTap: () => onDay(day),
    );
  }
}

/// «Meno ■■■■ Più ascolti».
class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap4),
      child: Wrap(
        spacing: CcDims.gap6,
        runSpacing: CcDims.gap4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(context.l10n.historyLegendLess, style: style),
          for (var level = 1; level <= 4; level++)
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.cc.heat(level).fill,
                borderRadius: BorderRadius.circular(CcDims.rList),
              ),
              child: const SizedBox.square(dimension: CcDims.gap16),
            ),
          Text(context.l10n.historyLegendMore, style: style),
        ],
      ),
    );
  }
}
