import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/artist_avatar.dart';
import '../../widgets/section_header.dart';
import '../stats/stats_screen.dart';
import 'home_row.dart';

/// The month so far, once there are ten listens; null while it is not worth showing.
PeriodStats? monthStats(WidgetRef ref) {
  final today = DateTime.fromMillisecondsSinceEpoch(nowMs());
  if ((ref.watch(monthPlaysProvider).value ?? 0) < 10) return null;
  final s = ref
      .watch(periodStatsProvider((year: false, y: today.year, m: today.month)))
      .value;
  return s == null || s.isEmpty ? null : s;
}

void _openStats(BuildContext context) =>
    ShellNav.open<void>(context, const StatsScreen());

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
    return HomeBlock(
      header: SectionHeader(
        l.statsYourMonth,
        actionLabel: l.showAll,
        onAction: () => _openStats(context),
      ),
      children: [
        Semantics(
          button: true,
          excludeSemantics: true,
          label: delta == null
              ? l.highlightsMonthSemantics(time)
              : l.highlightsMonthSemanticsDelta(time, delta),
          child: InkWell(
            onTap: () => _openStats(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                CcDims.margin,
                CcDims.gap8,
                CcDims.margin,
                CcDims.gap16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(time, style: theme.displaySmall),
                  // While last month loads the line keeps its space (no jump).
                  if (delta != null || prev == null)
                    Padding(
                      padding: const EdgeInsets.only(top: CcDims.gap4),
                      child: Text(delta ?? '\u00A0', style: theme.bodyMedium),
                    ),
                  const SizedBox(height: CcDims.gap12),
                  SizedBox(
                    height: CcDims.highlightBars,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: DayBarsPainter(
                        month.msPerBucket,
                        context.cc.accent,
                        context.cc.surface3,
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

/// One flat bar per day, as tall as the time played; an empty day is a thin stub.
class DayBarsPainter extends CustomPainter {
  DayBarsPainter(this.ms, this.color, this.emptyColor);

  final List<int> ms;
  final Color color, emptyColor;

  /// The bar rectangles, one per day; an empty day is a 2 dp stub.
  List<Rect> bars(Size size) {
    if (ms.isEmpty) return const [];
    final max = ms.reduce((a, b) => a > b ? a : b);
    const gap = 2.0;
    final w = (size.width - gap * (ms.length - 1)) / ms.length;
    return [
      for (var i = 0; i < ms.length; i++)
        () {
          final h = ms[i] == 0 || max == 0 ? 2.0 : ms[i] / max * size.height;
          return Rect.fromLTWH(i * (w + gap), size.height - h, w, h);
        }(),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rects = bars(size);
    for (var i = 0; i < rects.length; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rects[i], const Radius.circular(CcDims.rBar)),
        Paint()..color = ms[i] == 0 ? emptyColor : color,
      );
    }
  }

  @override
  bool shouldRepaint(DayBarsPainter old) =>
      old.color != color || old.emptyColor != emptyColor || old.ms != ms;
}

/// «Artisti del mese»: a row of faces, shown with the month block.
class HighlightsArtists extends ConsumerWidget {
  const HighlightsArtists({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = monthStats(ref);
    if (month == null || month.topArtists.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    return HomeBlock(
      header: SectionHeader(l.highlightsArtistsMonth),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            CcDims.gap8,
            0,
            CcDims.gap8,
            CcDims.gap12,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final a in month.topArtists.take(4))
                Expanded(
                  child: Semantics(
                    button: true,
                    excludeSemantics: true,
                    label: l.highlightsArtistSemantics(
                      a.name ?? l.unknownArtist,
                      l.statsPlays(a.plays),
                    ),
                    child: InkWell(
                      onTap: () => _openStats(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: CcDims.gap4,
                          vertical: CcDims.gap8,
                        ),
                        child: Column(
                          children: [
                            ArtistAvatar(
                              name: a.name,
                              size: CcDims.highlightFace,
                              coverKey: a.coverKey,
                            ),
                            const SizedBox(height: CcDims.gap8),
                            Text(
                              a.name ?? l.unknownArtist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: theme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
