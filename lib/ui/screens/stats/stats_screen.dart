import 'package:material_ui/material_ui.dart';
import '../../widgets/page_frame.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/segmented_blocks.dart';
import '../../../providers/artist_photo_providers.dart';
import 'stats_podium.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/async_body.dart';

/// What was listened to in a month or a year (the body is [StatsPodium]).
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key, this.now, this.month});

  /// The month shown first (the History opens its own); the current one when null.
  final DateTime? month;

  /// For tests: the date that counts as today.
  final DateTime? now;

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  late DateTime _now;
  late StatsPeriod _period;
  final _scroll = ScrollController();

  /// The last month looked at, so Anno then Mese comes back to it (D-363).
  late int _lastMonth;

  /// The last loaded stats, shown dimmed while the next period loads.
  PeriodStats? _shown;

  @override
  void initState() {
    super.initState();
    _now = widget.now ?? _noon(ref.read(todayProvider));
    final month = widget.month;
    _period = month == null ? StatsPeriod.containing(_now, year: false) : StatsPeriod.month(month.year, month.month);
    _lastMonth = _period.start.month;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Inside the day, so «started before now» includes today.
  static DateTime _noon(DateTime day) => DateTime(day.year, day.month, day.day, 12);

  /// A new day: the current period stays the current one.
  void _follow(DateTime day) {
    if (widget.now != null) return;
    final current = StatsPeriod.containing(_now, year: _period.isYear).start == _period.start;
    setState(() {
      _now = _noon(day);
      if (!current) return;
      _period = StatsPeriod.containing(_now, year: _period.isYear);
      _lastMonth = _now.month;
    });
  }

  void _go(StatsPeriod p) {
    // A new period is read from the top.
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _period = p;
      if (!p.isYear) _lastMonth = p.start.month;
    });
  }

  void _setYear(bool year) {
    if (year) return _go(StatsPeriod.year(_period.start.year));
    var m = StatsPeriod.month(_period.start.year, _lastMonth);
    if (!m.start.isBefore(_now)) m = StatsPeriod.containing(_now, year: false);
    _go(m);
  }

  bool get _canGoNext => _period.next.start.isBefore(_now);

  String _title(String locale) => _period.isYear
      ? '${_period.start.year}'
      : DateFormat.yMMMM(locale).format(_period.start);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    ref.listen(todayProvider, (_, day) => _follow(day));
    final stats = ref.watch(
      periodStatsProvider((
        year: _period.isYear,
        y: _period.start.year,
        m: _period.start.month,
      )),
    );
    // Kept alive by the page: leaving it stops the queued photo downloads.
    ref.watch(artistPhotoVisitProvider);
    final cur = stats.value;
    if (cur != null && !cur.isEmpty) _shown = cur;
    // While the next period loads, the last one stays, dimmed and inert.
    final shown = cur ?? (stats.isLoading ? _shown : null);
    final stale = cur == null && shown != null;
    return Scaffold(
      appBar: CcAppBar(contentWidth: PageFrame.maxWidth, title: l.statsTitle),
      body: PageFrame(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= CcDims.statsTwoColumns * MediaQuery.textScalerOf(context).scale(1);
            final head = [
              if (wide)
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(width: CcDims.sidePanelWidth, child: _segments(context)),
                    SizedBox(width: CcDims.sidePanelWidth, child: _periodRow(context)),
                  ],
                )
              else ...[
                _segments(context),
                _periodRow(context),
              ],
            ];
            if (shown == null) {
              return Column(
                children: [
                  ...head,
                  Expanded(
                    child: AsyncBody(
                      value: stats,
                      onRetry: () => ref.invalidate(periodStatsProvider),
                      loading: const _Loading(),
                      data: (_) => const SizedBox.shrink(),
                    ),
                  ),
                ],
              );
            }
            // Selector and period scroll away with the page.
            return ListView(
              controller: _scroll,
              padding: const EdgeInsets.only(bottom: CcDims.gap24).add(EdgeInsets.zero.withDock(context)),
              children: [
                ...head,
                Opacity(
                  opacity: stale ? 0.5 : 1,
                  child: IgnorePointer(
                    ignoring: stale,
                    child: ExcludeFocus(
                      excluding: stale,
                      child: ExcludeSemantics(
                        excluding: stale,
                        child: StatsPodium(stats: shown, now: _now, wide: wide, width: box.maxWidth),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _segments(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, 0),
      // One track, as in the mockup: the unselected block melts into it.
      child: DecoratedBox(
        decoration: BoxDecoration(color: context.cc.surface1, borderRadius: BorderRadius.circular(CcDims.rSheet)),
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap4),
          child: SegmentedBlocks<bool>(
            radius: CcDims.rCard,
            idleWeight: FontWeight.w700,
            items: [
              BlockItem(value: false, label: l.statsMonth),
              BlockItem(value: true, label: l.statsYear),
            ],
            selected: _period.isYear,
            onChanged: _setYear,
          ),
        ),
      ),
    );
  }

  Widget _periodRow(BuildContext context) {
    final l = context.l10n;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: l.statsPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => _go(_period.previous),
        ),
        Flexible(
          child: Text(
            _title(Localizations.localeOf(context).toString()),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: l.statsNext,
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: _canGoNext ? () => _go(_period.next) : null,
        ),
      ],
    );
  }
}

/// The shape of the page: the large picture, the chart and a few rows.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(CcDims.margin),
    children: [
      ExcludeSemantics(
        child: Container(
          height: CcDims.heroHeight,
          decoration: BoxDecoration(color: context.cc.surface2, borderRadius: BorderRadius.circular(CcDims.rCard)),
        ),
      ),
      const SizedBox(height: CcDims.gap16),
      const SizedBox(height: CcDims.statsBars, child: Skeleton.bars()),
      const SizedBox(height: CcDims.gap16),
      const ExcludeSemantics(child: Skeleton.list(rows: 3, rowHeight: CcDims.rankRow)),
    ],
  );
}
