import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/text/format_utils.dart';
import '../../../data/repositories/stats_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/artist_photo_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/ranking/album_grid.dart';
import '../../widgets/ranking/artist_hero.dart';
import '../../widgets/ranking/big_time.dart';
import '../../widgets/ranking/ranking_row.dart';
import 'stats_actions.dart';
import 'stats_charts.dart';
import 'stats_excluded_section.dart';
import 'stats_facts.dart';
import 'stats_full_list_screen.dart';

const _side = EdgeInsets.symmetric(horizontal: CcDims.margin);

/// The body of a loaded period, «Il podio»: the first artist, the time, the
/// bars and the rankings; under ten listens only time, bars and tracks.
class StatsPodium extends ConsumerWidget {
  const StatsPodium({super.key, required this.stats, required this.now, required this.wide, required this.width});

  final PeriodStats stats;
  final DateTime now;

  /// Two columns, the body being [width] wide.
  final bool wide;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final full = stats.plays >= kStatsMinPlays;
    // Only the artists on screen: the first and the four or five below it.
    final artists = stats.topArtists.take(wide ? 6 : 5).toList();
    if (full) {
      requestPhotos(ref.watch(artistPhotoVisitProvider), artists);
    }
    final List<Widget> children;
    if (!full) {
      children = [..._totals(context), _bars(context), ..._few(context, ref), const StatsExcludedEntry()];
    } else {
      // Half of the body at most, so the right column keeps room.
      final left = (width * 0.4).clamp(CcDims.heroHeight, CcDims.heroHeightWide);
      final hero = artists.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.margin, 0),
              child: ArtistHero(
                item: artists.first,
                year: stats.period.isYear,
                height: wide ? left : null,
                onTap: rankTap(context, ref, RankKind.artists, stats.topArtists, 0),
              ),
            );
      final first = stats.firstId;
      final facts = StatsFacts(
        stats: stats,
        onFirst: first == null ? null : () => playRanking(ref, [first], first),
      );
      final ranked = _artists(context, ref, artists);
      final tracks = _tracks(context, ref);
      final albums = _albums(context, ref);
      final hours = [_Head(context.l10n.statsHoursTitle), StatsHours(perHour: stats.perHour)];
      children = wide
          ? [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: left,
                    child: _column([hero, ..._totals(context), facts, ...hours, const StatsExcludedEntry()]),
                  ),
                  Expanded(
                    child: _column([
                      _bars(context),
                      // Side by side where each still has room for names.
                      if (width - left >= CcDims.sheetMaxWidth)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [Expanded(child: _column(ranked)), Expanded(child: _column(tracks))],
                        )
                      else ...[...ranked, ...tracks],
                      ...albums,
                    ]),
                  ),
                ],
              ),
            ]
          : [hero, ..._totals(context), _bars(context), facts, ...ranked, ...tracks, ...albums, ...hours, const StatsExcludedEntry()];
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: CcDims.gap24).add(EdgeInsets.zero.withDock(context)),
      children: children,
    );
  }

  Widget _column(List<Widget> children) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);

  List<Widget> _totals(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final counts = stats.plays == 0
        ? l.statsPlays(0)
        : '${l.statsPlays(stats.plays)}, ${l.statsDistinct(stats.distinctTracks)}';
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap16, CcDims.margin, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BigTime(formatListened(l, stats.playedMs), size: 38),
            const SizedBox(height: CcDims.gap4),
            Text(counts, style: theme.bodyMedium?.copyWith(color: context.cc.textMuted)),
            if (stats.plays >= kStatsMinPlays) StatsComparison(stats),
          ],
        ),
      ),
    ];
  }

  Widget _bars(BuildContext context) {
    final l = context.l10n;
    final locale = l.localeName;
    final p = stats.period;
    final starts = p.bucketStarts;
    String month(DateTime d) => toBeginningOfSentenceCase(DateFormat.MMMM(locale).format(d));
    return StatsCard(
      child: StatsBars(
        key: ValueKey((p.isYear, p.start)),
        values: stats.msPerBucket,
        axisOf: [for (final d in starts) p.isYear ? month(d).substring(0, 1) : '${d.day}'],
        steps: p.isYear ? const [1, 2, 3, 4, 6] : const [1, 5, 10],
        // Months: Jan, Mar…; days: 1, 5, 10… (the first always).
        showAxis: (i, n) => p.isYear ? i % n == 0 : n == 1 || i == 0 || (i + 1) % n == 0,
        // «12 mar, 2 h 14 min»; a bar after today is not selectable.
        valueOf: [
          for (var i = 0; i < starts.length; i++)
            if (!starts[i].isBefore(now))
              null
            else
              l.statsBarValue(
                p.isYear
                    ? month(starts[i])
                    : DateUtils.isSameDay(starts[i], now)
                    ? l.statsToday(DateFormat.MMMd(locale).format(starts[i]))
                    : DateFormat.MMMd(locale).format(starts[i]),
                formatListened(l, stats.msPerBucket[i]),
              ),
        ],
        semanticsLabel: '${formatListened(l, stats.playedMs)}, ${l.statsPlays(stats.plays)}',
      ),
    );
  }

  List<Widget> _rows(BuildContext context, WidgetRef ref, RankKind kind, List<RankedItem> items, int from, int to, {bool bar = true, bool lead = false}) => [
    for (var i = from; i < to && i < items.length; i++)
      Padding(
        padding: _side,
        child: RankingRow(
          rank: i + 1,
          item: items[i],
          isArtist: kind == RankKind.artists,
          lead: lead && i == 0,
          max: bar ? items.first.plays : null,
          onTap: rankTap(context, ref, kind, items, i),
        ),
      ),
  ];

  /// «Mostra tutti», only when the page leaves something out.
  Widget _head(BuildContext context, String title, RankKind kind, {required bool more}) {
    final l = context.l10n;
    final p = stats.period;
    return _Head(
      title,
      action: more ? l.statsShowAll : null,
      actionLabel: switch (kind) {
        RankKind.artists => l.statsShowAllArtists,
        RankKind.tracks => l.statsShowAllTracks,
        RankKind.albums => l.statsShowAllAlbums,
      },
      onAction: () => openOnce(
        context,
        StatsFullListScreen(kind: kind, period: (year: p.isYear, y: p.start.year, m: p.start.month)),
      ),
    );
  }

  List<Widget> _artists(BuildContext context, WidgetRef ref, List<RankedItem> shown) => shown.length < 2
      ? const []
      : [
          _head(context, context.l10n.statsTopArtists, RankKind.artists, more: stats.topArtists.length > shown.length),
          ..._rows(context, ref, RankKind.artists, stats.topArtists, 1, shown.length),
        ];

  List<Widget> _tracks(BuildContext context, WidgetRef ref) => stats.topTracks.isEmpty
      ? const []
      : [
          _head(context, context.l10n.statsTopTracks, RankKind.tracks, more: stats.topTracks.length > 5),
          ..._rows(context, ref, RankKind.tracks, stats.topTracks, 0, 5, lead: !wide),
        ];

  List<Widget> _albums(BuildContext context, WidgetRef ref) => stats.topAlbums.isEmpty
      ? const []
      : [
          // The button and the grid follow the same width.
          LayoutBuilder(
            builder: (context, box) => _column([
              _head(
                context,
                context.l10n.statsTopAlbums,
                RankKind.albums,
                more: stats.topAlbums.length > AlbumGrid.shownFor(box.maxWidth - _side.horizontal),
              ),
              Padding(
                padding: _side,
                child: AlbumGrid(
                  items: stats.topAlbums,
                  onTap: (i) => rankTap(context, ref, RankKind.albums, stats.topAlbums, i),
                ),
              ),
            ]),
          ),
        ];

  List<Widget> _few(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    Widget note(List<Widget> lines) => StatsCard(
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines),
        ),
      ),
    );
    if (stats.isEmpty) {
      return [
        note([Text(l.statsEmpty, style: theme.titleSmall), Text(l.statsEmptyHelp, style: theme.bodyMedium)]),
      ];
    }
    return [
      _Head(l.statsPlayedTracks),
      ..._rows(context, ref, RankKind.tracks, stats.topTracks, 0, stats.topTracks.length, bar: false),
      note([Text(l.statsFewNote, style: theme.bodyMedium)]),
    ];
  }
}

/// A section title, a heading for screen readers, with an optional action that
/// wraps under it at large text.
class _Head extends StatelessWidget {
  const _Head(this.title, {this.action, this.actionLabel, this.onAction});

  final String title;
  final String? action, actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap12, CcDims.margin, 0),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CcDims.sectionHeaderHeight),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runAlignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
            if (action != null)
              TextButton(
                onPressed: onAction,
                child: Semantics(label: actionLabel, excludeSemantics: true, child: Text(action!)),
              ),
          ],
        ),
      ),
    ),
  );
}
