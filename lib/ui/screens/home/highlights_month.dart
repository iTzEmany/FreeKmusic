import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/text/format_utils.dart';
import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/ranking/artist_hero.dart';
import '../../widgets/ranking/big_time.dart';
import '../../widgets/section_header.dart';
import '../stats/stats_actions.dart';
import '../stats/stats_screen.dart';
import 'home_row.dart';

/// The month so far, once there are ten listens; null while it is not worth showing.
PeriodStats? monthStats(WidgetRef ref) {
  final today = DateTime.fromMillisecondsSinceEpoch(nowMs());
  if ((ref.watch(monthPlaysProvider).value ?? 0) < kStatsMinPlays) return null;
  final s = ref
      .watch(periodStatsProvider((year: false, y: today.year, m: today.month)))
      .value;
  return s == null || s.isEmpty ? null : s;
}

/// «Dicembre»: the capitalised name of the current month, by the app clock.
String monthTitle(String locale) {
  final name = DateFormat.MMMM(locale).format(DateTime.fromMillisecondsSinceEpoch(nowMs()));
  return name[0].toUpperCase() + name.substring(1);
}

void _openStats(BuildContext context) => openOnce(context, const StatsScreen());

/// «Il tuo mese»: the time listened as a big number, a bar per day and the
/// difference from last month as text. A tap anywhere opens the stats.
class HighlightsMonth extends ConsumerWidget {
  const HighlightsMonth({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = monthStats(ref);
    if (month == null) return const SizedBox.shrink();
    final l = context.l10n;
    final today = DateTime.fromMillisecondsSinceEpoch(nowMs());
    final before = DateTime(today.year, today.month - 1);
    final prev = ref
        .watch(periodStatsProvider((year: false, y: before.year, m: before.month)))
        .value;
    final diff = prev == null || prev.isEmpty ? 0 : month.playedMs - prev.playedMs;
    final time = formatListened(l, month.playedMs);
    // Under a minute of difference the text would say «0 min».
    final delta = diff.abs() < 60000
        ? null
        : diff > 0
        ? l.highlightsDeltaMore(formatListened(l, diff))
        : l.highlightsDeltaLess(formatListened(l, -diff));
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    final locale = l.localeName;
    final days = month.msPerBucket;
    final longest = days.isEmpty ? 0 : days.reduce(math.max);
    String day(int d) => DateFormat.MMMd(locale).format(DateTime(today.year, today.month, d));
    final muted = theme.bodyMedium?.copyWith(color: cc.textMuted, fontSize: 14);
    final fact = longest > 0
        ? '${day(days.indexOf(longest) + 1)}, ${formatListened(l, longest)}'
        : null;
    final spoken = delta == null
        ? l.highlightsMonthSemantics(time)
        : l.highlightsMonthSemanticsDelta(time, delta);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return HomeBlock(
      header: SectionHeader(
        l.statsYourMonth,
        subtitle: monthTitle(locale),
        actionLabel: l.showAll,
        onAction: () => _openStats(context),
      ),
      children: [
        Semantics(
          button: true,
          excludeSemantics: true,
          label: fact == null ? spoken : '$spoken. ${l.highlightsLongestDay} $fact',
          child: InkWell(
            onTap: () => _openStats(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                CcDims.margin,
                CcDims.gap4,
                CcDims.margin,
                CcDims.gap16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BigTime(time),
                  Padding(
                    padding: const EdgeInsets.only(top: CcDims.gap4),
                    child: Text(l.highlightsSoFar, style: muted),
                  ),
                  // While last month loads the line keeps its space (no jump).
                  if (delta != null || prev == null)
                    Padding(
                      padding: const EdgeInsets.only(top: CcDims.gap8),
                      child: Row(
                        children: [
                          if (delta == null)
                            const SizedBox(height: CcDims.gap20)
                          else
                            Icon(
                              diff > 0 ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                              size: 20,
                              color: cc.accentSoft,
                            ),
                          Flexible(
                            child: Text(
                              delta ?? '\u00A0',
                              style: muted?.copyWith(
                                color: cc.accentSoft,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: CcDims.gap16),
                  SizedBox(
                    height: CcDims.highlightBars,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: DayBarsPainter(
                        days,
                        dark ? cc.accentSoft : cc.accent,
                        cc.surface3,
                        cc.text,
                      ),
                    ),
                  ),
                  if (days.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: CcDims.gap6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final d in [1, days.length ~/ 2, days.length])
                            Text(
                              day(d),
                              style: theme.labelSmall?.copyWith(color: cc.textMuted),
                            ),
                        ],
                      ),
                    ),
                  if (fact != null)
                    Padding(
                      padding: const EdgeInsets.only(top: CcDims.gap8),
                      child: Text.rich(
                        TextSpan(
                          style: muted,
                          children: [
                            TextSpan(text: '${l.highlightsLongestDay} '),
                            TextSpan(
                              text: fact,
                              style: TextStyle(color: cc.text, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One flat bar per day, as tall as the time played; an empty day is a 4 dp stub
/// and the longest day is drawn in [peakColor].
class DayBarsPainter extends CustomPainter {
  DayBarsPainter(this.ms, this.color, this.emptyColor, this.peakColor);

  final List<int> ms;
  final Color color, emptyColor, peakColor;

  /// The bar rectangles, one per day; an empty day is a 4 dp stub.
  List<Rect> bars(Size size) {
    if (ms.isEmpty) return const [];
    final max = ms.reduce(math.max);
    const gap = 3.0;
    final w = (size.width - gap * (ms.length - 1)) / ms.length;
    return [
      for (var i = 0; i < ms.length; i++)
        () {
          final h = ms[i] == 0 || max == 0
              ? 4.0
              : math.max(6.0, ms[i] / max * size.height);
          return Rect.fromLTWH(i * (w + gap), size.height - h, w, h);
        }(),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rects = bars(size);
    // The first of the longest days, the one the fact line names.
    final peak = ms.isEmpty ? -1 : ms.indexOf(ms.reduce(math.max));
    const r = Radius.circular(CcDims.rBar);
    for (var i = 0; i < rects.length; i++) {
      final empty = ms[i] == 0;
      canvas.drawRRect(
        empty
            ? RRect.fromRectAndRadius(rects[i], r)
            : RRect.fromRectAndCorners(rects[i], topLeft: r, topRight: r),
        Paint()..color = empty ? emptyColor : (i == peak ? peakColor : color),
      );
    }
  }

  @override
  bool shouldRepaint(DayBarsPainter old) =>
      old.color != color ||
      old.emptyColor != emptyColor ||
      old.peakColor != peakColor ||
      old.ms != ms;
}

/// «Artista del mese»: the month's first artist, shown with the month block.
class HighlightsArtist extends ConsumerWidget {
  const HighlightsArtist({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = monthStats(ref);
    if (month == null || month.topArtists.isEmpty) return const SizedBox.shrink();
    return HomeBlock(
      children: [
        Padding(
          padding: const EdgeInsets.all(CcDims.gap12),
          child: ArtistHero(
            item: month.topArtists.first,
            year: false,
            small: true,
            onTap: () => _openStats(context),
          ),
        ),
      ],
    );
  }
}
