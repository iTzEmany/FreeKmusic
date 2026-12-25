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
  const StatsScreen({super.key, this.now});

  /// For tests: the date that counts as today.
  final DateTime? now;

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  late DateTime _now;
  late StatsPeriod _period;

  /// The last month looked at, so Anno then Mese comes back to it (D-363).
  late int _lastMonth;

  /// The last loaded stats, shown dimmed while the next period loads.
  PeriodStats? _shown;

  @override
  void initState() {
    super.initState();
    _now = widget.now ?? DateTime.now();
    _period = StatsPeriod.containing(_now, year: false);
    _lastMonth = _now.month;
  }

  void _go(StatsPeriod p) => setState(() {
    _period = p;
    if (!p.isYear) _lastMonth = p.start.month;
  });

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
      appBar: CcAppBar(title: l.statsTitle),
      body: PageFrame(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= CcDims.statsTwoColumns * MediaQuery.textScalerOf(context).scale(1);
            return Column(
              children: [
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
                Expanded(
                  child: shown != null
                      ? Opacity(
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
                        )
                      : AsyncBody(
                          value: stats,
                          onRetry: () => ref.invalidate(periodStatsProvider),
                          loading: const _Loading(),
                          data: (_) => const SizedBox.shrink(),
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
      child: SegmentedBlocks<bool>(
        items: [
          BlockItem(value: false, icon: Icons.calendar_view_month_rounded, label: l.statsMonth),
          BlockItem(value: true, icon: Icons.date_range_rounded, label: l.statsYear),
        ],
        selected: _period.isYear,
        onChanged: _setYear,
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
