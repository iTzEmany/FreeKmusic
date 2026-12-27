import 'dart:math' as math;

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/repositories/podcast_repository.dart' show PodcastSummary;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/podcast_discover_providers.dart';
import '../../../providers/podcast_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/podcast/apple_podcasts.dart' show PodcastGenre;
import '../../../services/radio/country_names.dart' show countryNameIn;
import '../../../core/theme/palette.dart' show categoryColor;
import '../../theme/tokens.dart';
import '../../widgets/error_state.dart';
import '../../widgets/genre_grid.dart';
import '../../widgets/section_header.dart';
import '../../widgets/skeleton.dart';
import 'podcast_chart_cells.dart';
import 'podcast_country_chips.dart';
import 'podcast_discover_widgets.dart' show openPodcastListing;
import 'podcast_texts.dart';

const _page = 10, _max = 100;

/// The charts of Search › Podcast (country chips, numbered grid, categories), or
/// with [genreId] the grid of one category.
class PodcastChartView extends ConsumerStatefulWidget {
  const PodcastChartView({super.key, this.genreId, this.onGenre});

  final String? genreId;

  /// A category tile was tapped.
  final ValueChanged<PodcastGenre>? onGenre;

  @override
  ConsumerState<PodcastChartView> createState() => _PodcastChartViewState();
}

class _PodcastChartViewState extends ConsumerState<PodcastChartView> {
  int _shown = _page;

  /// While «Nel mondo» fills up: the order on screen, kept from the first scroll or «Mostra altri».
  List<String>? _frozen;
  List<PodcastListing> _onScreen = const [];
  bool _collecting = false;

  void _freeze() {
    if (_collecting && _onScreen.isNotEmpty) _frozen ??= [for (final l in _onScreen) l.appleId!];
  }

  List<PodcastListing> _ordered(List<PodcastListing> items) {
    final frozen = _frozen;
    if (frozen == null) return items;
    final byId = {for (final l in items) l.appleId!: l};
    final kept = frozen.toSet();
    return [
      for (final id in frozen) ?byId[id],
      for (final l in items)
        if (!kept.contains(l.appleId)) l,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final genreId = widget.genreId;
    final chosen = ref.watch(settingsProvider.select((s) => s.podcastChartCountry));
    // Another country is another list: back to ten, in its own order.
    ref.listen(settingsProvider.select((s) => s.podcastChartCountry), (_, _) {
      setState(() {
        _shown = _page;
        _frozen = null;
      });
    });
    final world = genreId == null && chosen.isEmpty;
    // Failures are logged once, when they arrive, not at every rebuild.
    if (world) {
      ref.listen(podcastWorldChartProvider, (_, v) => _log('podcast chart failed', v));
    } else {
      ref.listen(podcastChartProvider(genreId), (_, v) => _log('podcast chart failed', v));
    }
    if (genreId == null) ref.listen(podcastGenresProvider, (_, v) => _log('podcast categories failed', v));
    return NotificationListener<UserScrollNotification>(
      onNotification: (n) {
        if (n.metrics.axis == Axis.vertical && n.direction != ScrollDirection.idle) _freeze();
        return false;
      },
      child: CustomScrollView(
        slivers: [
          if (genreId == null) ..._head(context, chosen) else SliverToBoxAdapter(child: _countryLine(context)),
          ...(world ? _worldSlivers(context) : _countrySlivers(context)),
          if (genreId == null) ..._categories(context),
          SliverToBoxAdapter(child: SizedBox(height: CcDims.gap24 + context.dockInset)),
        ],
      ),
    );
  }

  String _name(BuildContext context, String code) =>
      countryNameIn(code.toUpperCase(), Localizations.localeOf(context).languageCode, code.toUpperCase());

  /// The section always says which country (D-1123).
  List<Widget> _head(BuildContext context, String chosen) => [
    SliverToBoxAdapter(
      child: SectionHeader(
        context.l10n.settingsSecCharts,
        subtitle: chosen.isEmpty ? context.l10n.podcastWorld : _name(context, chosen),
      ),
    ),
    const SliverToBoxAdapter(child: PodcastCountryChips()),
  ];

  Widget _countryLine(BuildContext context) => _note(context, _name(context, ref.watch(podcastCountryProvider)));

  Widget _note(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap4),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted)),
  );

  void _log(String what, AsyncValue<Object?> v) {
    if (v.hasError && !v.isLoading) AppLog.w(what, v.error, v.stackTrace);
  }

  /// The chart's «Riprova» brings back the categories that failed with it.
  List<Widget> _error(VoidCallback retry) => [
    SliverToBoxAdapter(
      child: ErrorState(
        message: context.l10n.podcastChartError,
        onRetry: () {
          retry();
          if (ref.read(podcastGenresProvider).hasError) ref.invalidate(podcastGenresProvider);
        },
      ),
    ),
  ];

  List<Widget> _loading() => const [SliverToBoxAdapter(child: Skeleton.gridCell())];

  List<Widget> _worldSlivers(BuildContext context) {
    final chart = ref.watch(podcastWorldChartProvider);
    final value = chart.value;
    _collecting = !(value?.done ?? false);
    if (!_collecting) _frozen = null;
    if (chart.hasError && !chart.isLoading) {
      _collecting = false;
      return _error(() => ref.invalidate(podcastWorldChartProvider));
    }
    // No list on screen: nothing a scroll could freeze (the one of another country).
    if (value == null) _onScreen = const [];
    return [
      SliverToBoxAdapter(child: _progress(context, value?.countries ?? 0, value?.done ?? false, value?.oldest)),
      if (value == null) ..._loading() else ..._grid(context, _ordered([for (final e in value.entries) PodcastListing.chart(e)])),
    ];
  }

  /// «Raccolta da n di 10 paesi» with its bar; then the date of the oldest copy.
  Widget _progress(BuildContext context, int countries, bool done, DateTime? oldest) {
    final l = context.l10n;
    const total = 10;
    final locale = Localizations.localeOf(context).toString();
    final text = done && oldest != null
        ? l.podcastCollected(countries, DateFormat.MMMd(locale).add_Hm().format(oldest))
        : l.podcastCollecting(countries, total);
    return Column(
      key: const ValueKey('podcast-collected'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _note(context, text),
        // The bar keeps its room when it goes: the list does not jump.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
          child: SizedBox(
            height: CcDims.gap4,
            child: done ? null : LinearProgressIndicator(value: countries / total, semanticsLabel: text),
          ),
        ),
        if (done && countries < total)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
            child: TextButton(
              onPressed: () => ref.invalidate(podcastWorldChartProvider),
              child: Text(l.retry),
            ),
          ),
      ],
    );
  }

  List<Widget> _countrySlivers(BuildContext context) {
    _collecting = false;
    final genreId = widget.genreId;
    return ref
        .watch(podcastChartProvider(genreId))
        .when(
          skipLoadingOnRefresh: false,
          loading: _loading,
          error: (_, _) => _error(() => ref.invalidate(podcastChartProvider(genreId))),
          data: (items) => _grid(context, items),
        );
  }

  List<Widget> _grid(BuildContext context, List<PodcastListing> items) {
    _onScreen = items;
    final total = math.min(items.length, _max);
    final count = math.min(_shown, total);
    final subs = PodcastSubscriptions(ref.watch(podcastsProvider).value ?? const <PodcastSummary>[]);
    final cells = [
      for (final (i, item) in items.take(count).indexed)
        (item: item, rank: i + 1, id: subs.idOf(item), open: () => openPodcastListing(context, item, subs.idOf(item))),
    ];
    return [
      PodcastChartCells(cells: cells),
      if (count < total)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.margin, CcDims.gap8),
            child: OutlinedButton(
              key: const ValueKey('podcast-more'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(CcDims.gap48)),
              onPressed: () {
                _freeze();
                setState(() => _shown += _page);
              },
              child: Text(context.l10n.lcheckShowMore(math.min(_page, total - count))),
            ),
          ),
        ),
    ];
  }

  /// The tiles of the Apple categories; none while (or if) Apple does not answer.
  List<Widget> _categories(BuildContext context) {
    final l = context.l10n;
    final answer = ref.watch(podcastGenresProvider);
    if (answer.hasError && !answer.isLoading) {
      return [
        SliverToBoxAdapter(child: SectionHeader(l.podcastCategories)),
        SliverToBoxAdapter(
          child: Center(
            child: TextButton(
              key: const ValueKey('podcast-genres-retry'),
              onPressed: () => ref.invalidate(podcastGenresProvider),
              child: Text(l.retry),
            ),
          ),
        ),
      ];
    }
    final genres = [...?answer.value]
      ..sort((a, b) => podcastGenreName(l, a).toLowerCase().compareTo(podcastGenreName(l, b).toLowerCase()));
    if (genres.isEmpty) return const [];
    return [
      SliverToBoxAdapter(
        child: SectionHeader(l.podcastCategories, subtitle: _name(context, ref.watch(podcastCountryProvider))),
      ),
      GenreGrid(
        columns: 2,
        wideColumns: 6,
        minColumns: 1,
        items: [
          for (final (i, g) in genres.indexed) GenreItem(g.id, podcastGenreName(l, g), color: categoryColor(i)),
        ],
        onSelect: (id) => widget.onGenre?.call(genres.firstWhere((g) => g.id == id)),
      ),
    ];
  }
}
