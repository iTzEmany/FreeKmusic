import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/text/format_utils.dart';
import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';

/// The surface the facts and the charts sit on.
class StatsCard extends StatelessWidget {
  const StatsCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap12, CcDims.margin, 0),
    child: Material(
      color: context.cc.surface1,
      borderRadius: BorderRadius.circular(CcDims.rCard),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap16, vertical: CcDims.gap8),
        child: child,
      ),
    ),
  );
}

String _cap(String s) => toBeginningOfSentenceCase(s);

/// «1–19 novembre», «novembre», «gennaio–dicembre 2025»: [end] is exclusive.
String comparisonLabel(BuildContext context, ({DateTime start, DateTime end, int playedMs}) c, {required bool year}) {
  final l = context.l10n;
  final locale = l.localeName;
  final last = DateTime(c.end.year, c.end.month, c.end.day - 1);
  final month = DateFormat.MMMM(locale);
  if (year) {
    if (last.month == 12) return '${c.start.year}';
    if (last.month == 1) return DateFormat.yMMMM(locale).format(c.start);
    return l.statsRangeMonths(month.format(c.start), month.format(last), '${c.start.year}');
  }
  if (c.end.day == 1) return month.format(c.start);
  if (last.day == 1) return DateFormat.MMMMd(locale).format(c.start);
  return l.statsRangeDays('${c.start.day}', '${last.day}', month.format(c.start));
}

/// The difference from the compared stretch, the same on Home and in Statistics.
({int diff, int beforeMs, String range})? periodDelta(BuildContext context, PeriodStats stats) {
  final c = stats.comparison;
  if (c == null) return null;
  return (diff: stats.playedMs - c.playedMs, beforeMs: c.playedMs, range: comparisonLabel(context, c, year: stats.period.isYear));
}

/// «+1 h 54 min rispetto a 1–19 novembre (19 h 52 min)»; nothing without a comparison.
class StatsComparison extends StatelessWidget {
  const StatsComparison(this.stats, {super.key});

  final PeriodStats stats;

  @override
  Widget build(BuildContext context) {
    final d = periodDelta(context, stats);
    if (d == null) return const SizedBox.shrink();
    final l = context.l10n;
    final style = Theme.of(context).textTheme.bodyMedium;
    final (:diff, :beforeMs, :range) = d;
    final before = formatListened(l, beforeMs);
    // Under a minute the difference would read «0 min».
    if (diff.abs() < 60000) return Text(l.statsSameAs(range, before), style: style);
    final time = formatListened(l, diff.abs());
    final than = l.statsComparedTo(range, before);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(
            text: '${diff > 0 ? '+' : '−'}$time',
            style: TextStyle(color: context.cc.text, fontWeight: FontWeight.w700),
          ),
          TextSpan(text: ' $than'),
        ],
      ),
      // A screen reader may skip the sign: say it in words.
      semanticsLabel: '${diff > 0 ? l.statsDeltaMore(time) : l.statsDeltaLess(time)} $than',
    );
  }
}

String hourRange(int h) =>
    '${h.toString().padLeft(2, '0')}:00–${((h + 1) % 24).toString().padLeft(2, '0')}:00';

/// Favourite hour, longest day (month in the year view) and first listen.
class StatsFacts extends StatelessWidget {
  const StatsFacts({super.key, required this.stats, this.onFirst});

  final PeriodStats stats;

  /// Null = the first track can not be played.
  final VoidCallback? onFirst;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = l.localeName;
    final year = stats.period.isYear;
    final fav = stats.favouriteHour;
    final longest = stats.longestBucket;
    final rows = [
      if (fav != null) _Fact(l.statsFavouriteHour, hourRange(fav), l.statsPlays(stats.perHour[fav])),
      if (longest != null)
        _Fact(
          year ? l.statsLongestMonth : l.statsLongestDay,
          year ? _cap(DateFormat.MMMM(locale).format(longest.start)) : DateFormat.MMMd(locale).format(longest.start),
          formatListened(l, longest.ms),
        ),
      if (stats.firstTitle != null && stats.firstAt != null)
        _Fact(l.statsFirstListen, stats.firstTitle!, DateFormat.MMMd(locale).format(stats.firstAt!), onTap: onFirst),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return StatsCard(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.title, this.value, this.note, {this.onTap});

  final String title, value, note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final label = Text(title, style: theme.bodyMedium?.copyWith(color: context.cc.textMuted));
    final strong = Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.titleSmall);
    final small = Text(note, style: theme.bodySmall?.copyWith(color: context.cc.textMuted));
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56, minWidth: double.infinity),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
        child: stacked
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [label, strong, small])
            : Row(
                children: [
                  SizedBox(width: CcDims.statsFactLabel, child: label),
                  const SizedBox(width: CcDims.gap12),
                  Expanded(child: strong),
                  const SizedBox(width: CcDims.gap12),
                  small,
                ],
              ),
      ),
    );
    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      label: '$title, $value, $note',
      child: onTap == null ? row : InkWell(onTap: onTap, child: row),
    );
  }
}

/// «A che ora ascolti»: a bar per local hour and the busiest one in words.
class StatsHours extends StatelessWidget {
  const StatsHours({super.key, required this.perHour});

  final List<int> perHour;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    var peak = 0;
    for (var h = 1; h < perHour.length; h++) {
      if (perHour[h] > perHour[peak]) peak = h;
    }
    final most = perHour[peak];
    if (most == 0) return const SizedBox.shrink();
    // On a tie no hour has more than every other.
    final line = perHour.where((n) => n == most).length == 1
        ? l.statsPeakHour(hourRange(peak), l.statsPlays(most))
        : '${hourRange(peak)}, ${l.statsPlays(most)}';
    return StatsCard(
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label: line,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: CcDims.gap8),
            SizedBox(
              height: CcDims.highlightBars,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final n in perHour)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: CcDims.rHair),
                        child: FractionallySizedBox(
                          heightFactor: n == 0 ? 0 : (n / most).clamp(0.05, 1),
                          child: ColoredBox(
                            color: n == most ? cc.accent : cc.accent.withValues(alpha: 0.45),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: CcDims.gap4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final h in const ['00', '06', '12', '18', '23'])
                  Text(h, style: theme.labelSmall?.copyWith(color: cc.textMuted)),
              ],
            ),
            const SizedBox(height: CcDims.gap8),
            // The hour range in bold, wherever the language puts it.
            Text.rich(
              TextSpan(
                style: theme.bodyMedium?.copyWith(color: cc.text),
                children: [
                  for (final (i, part) in line.split(hourRange(peak)).indexed) ...[
                    if (i > 0) TextSpan(text: hourRange(peak), style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: part),
                  ],
                ],
              ),
            ),
            const SizedBox(height: CcDims.gap8),
          ],
        ),
      ),
    );
  }
}
