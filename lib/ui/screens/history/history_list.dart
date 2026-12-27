import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/play_history_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../core/app_log.dart';
import '../../../core/text/format_utils.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/show_msg.dart' show showMsg;
import '../../widgets/track_actions.dart' show TrackAction;
import '../../widgets/track_row.dart';
import 'history_calendar.dart';

/// Listens of one track, one right after the other on the same day: one row, newest first.
typedef HistoryRun = List<HistoryEntry>;

typedef HistoryDay = ({DateTime day, List<HistoryRun> runs});

/// [entries] (newest first) by day and run. Built from everything loaded, so a run or a day cut between
/// two blocks joins up.
List<HistoryDay> historyDays(List<HistoryEntry> entries) {
  final days = <HistoryDay>[];
  for (final item in groupHistoryByDay(entries)) {
    if (item is DateTime) {
      days.add((day: item, runs: []));
      continue;
    }
    final entry = item as HistoryEntry;
    final runs = days.last.runs;
    if (runs.isNotEmpty && runs.last.first.track.id == entry.track.id) {
      runs.last.add(entry);
    } else {
      runs.add([entry]);
    }
  }
  return days;
}

/// «Oggi», «Ieri» or the date (with the year when it is not this one).
String historyDayLabel(BuildContext context, DateTime day, DateTime today) {
  final l = context.l10n;
  if (day == today) return l.historyToday;
  if (day == DateTime(today.year, today.month, today.day - 1)) return l.historyYesterday;
  final locale = Localizations.localeOf(context).toString();
  final format = day.year == today.year ? DateFormat.MMMMEEEEd(locale) : DateFormat.yMMMMEEEEd(locale);
  return capitalized(format.format(day));
}

/// The title of a day with its totals, pinned while its listens scroll under it.
class HistoryDayHeader extends StatelessWidget {
  const HistoryDayHeader({super.key, required this.title, required this.subtitle, this.selected = false});

  final String title, subtitle;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Semantics(
      header: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? cc.surface2 : Theme.of(context).scaffoldBackgroundColor,
          border: Border(bottom: BorderSide(color: cc.separator)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: CcDims.gap48, minWidth: double.infinity),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.titleSmall),
                Text(subtitle, style: theme.bodyMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «N ascolti, tempo» from the month's totals, so a day cut by a block is still right.
class _DayTotals extends ConsumerWidget {
  const _DayTotals({required this.day, required this.today, required this.selected});

  final DateTime day, today;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(historyMonthProvider((y: day.year, m: day.month)).select((v) => v.value?[day]));
    return HistoryDayHeader(
      title: historyDayLabel(context, day, today),
      subtitle: total == null ? '' : playsAndTime(context.l10n, total.plays, total.ms),
      selected: selected,
    );
  }
}

/// One sliver per day (a pinned header and its rows). [query] non-empty: «N trovati» and marked matches.
/// Rows and headers carry their day as [MetaData], which is how the screen knows the day on top.
List<Widget> historyDaySlivers(
  BuildContext context,
  WidgetRef ref, {
  required List<HistoryEntry> entries,
  required DateTime today,
  required DateTime? selected,
  required String query,
  required bool compact,
  required void Function(List<int> playIds) onRemove,
}) {
  final l = context.l10n;
  final time = DateFormat.Hm(Localizations.localeOf(context).toString());
  final extent = trackRowExtentOf(context, compact);
  final days = historyDays(entries);
  // What plays from here: one per row, in the order shown.
  final queue = [for (final d in days) for (final run in d.runs) run.first.track];
  var start = 0;
  final slivers = <Widget>[];
  for (final (:day, :runs) in days) {
    final from = start;
    start += runs.length;
    slivers.add(SliverMainAxisGroup(
      key: ValueKey(day),
      slivers: [
        PinnedHeaderSliver(
          child: MetaData(
            metaData: day,
            child: query.isEmpty
                ? _DayTotals(day: day, today: today, selected: day == selected)
                : HistoryDayHeader(
                    title: historyDayLabel(context, day, today),
                    subtitle: l.historyFound(runs.fold(0, (n, run) => n + run.length)),
                  ),
          ),
        ),
        SliverFixedExtentList.builder(
          itemExtent: extent,
          itemCount: runs.length,
          itemBuilder: (context, i) {
            final run = runs[i];
            final ids = [for (final e in run) e.play.id];
            TrackAction action(String label, String note, List<int> ids) =>
                TrackAction(Icons.delete_outline_rounded, label, () async => onRemove(ids), note: note);
            return MetaData(
              metaData: day,
              child: LiveTrackRow(
                track: run.first.track,
                compact: compact,
                highlight: query.isEmpty ? null : query,
                subtitleSuffix: time.format(run.first.at),
                keepSuffix: true,
                times: run.length,
                extra: run.length == 1
                    ? [action(l.historyRemove, l.historyRemoveNote, ids)]
                    : [
                        action(l.historyRemoveOne, l.historyRemoveNote, [ids.first]),
                        action(l.historyRemoveAll(run.length), l.historyRemoveAllNote, ids),
                      ],
                onTap: () async {
                  try {
                    await ref.read(playerControllerProvider).playFromList(
                        queue, from + i, context: const PlayContext(PlayContextKind.library));
                  } on Object catch (e, st) {
                    AppLog.e('history: play failed', e, st);
                    if (context.mounted) showMsg(context, l.historyActionFailed);
                  }
                },
              ),
            );
          },
        ),
      ],
    ));
  }
  return slivers;
}

/// The end of the list: more on the way, a failed block with «Riprova», or nothing older left.
class HistoryFooter extends StatelessWidget {
  const HistoryFooter({super.key, required this.blocks, required this.onRetry});

  final HistoryBlocks blocks;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final style = Theme.of(context).textTheme.bodyMedium;
    final Widget child;
    if (blocks.moreError != null) {
      child = Column(
        spacing: CcDims.gap8,
        children: [
          Text(l.historyMoreFailed, style: style, textAlign: TextAlign.center),
          OutlinedButton(onPressed: onRetry, child: Text(l.retry)),
        ],
      );
    } else if (blocks.loadingMore) {
      child = Semantics(
        liveRegion: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: CcDims.gap12,
          children: [
            if (!MediaQuery.disableAnimationsOf(context))
              const SizedBox.square(dimension: CcDims.gap16, child: CircularProgressIndicator(strokeWidth: CcDims.gap2)),
            Flexible(child: Text(l.historyLoadingMore, style: style)),
          ],
        ),
      );
    } else if (blocks.atEnd && blocks.query.isEmpty) {
      child = Text(l.historyEnd, style: style, textAlign: TextAlign.center);
    } else {
      return const SizedBox.shrink();
    }
    return Padding(padding: const EdgeInsets.all(CcDims.margin), child: child);
  }
}
