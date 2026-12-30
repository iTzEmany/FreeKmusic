import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/radio/radio_station.dart';
import '../../../core/text_utils.dart' show filterByText;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/radio_genre_provider.dart';
import '../../../providers/radio_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/clip_under_pinned.dart';
import '../../widgets/error_state.dart';
import '../../widgets/offline_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/skeleton.dart';
import 'radio_labels.dart';
import 'radio_sections.dart';
import 'radio_station_row.dart';

/// Rows left under the screen when the next page is asked.
const _ahead = 6;

/// Pages asked by themselves while the list is too short to scroll.
const _shortPages = 4;

/// The stations of one genre, a page at a time.
class RadioGenreScreen extends ConsumerStatefulWidget {
  const RadioGenreScreen({super.key, required this.tag});

  final String tag;

  @override
  ConsumerState<RadioGenreScreen> createState() => _RadioGenreScreenState();
}

class _RadioGenreScreenState extends ConsumerState<RadioGenreScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String _filter = '';
  final _scroll = ScrollController();
  RadioGenreKey? _filled;
  int _auto = 0;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  RadioGenreKey get _key => (tag: widget.tag, countryCode: ref.read(radioOnlyCountryProvider));

  /// Near the end of the list: the next page. Not while filtering (a short
  /// match would pull every page), nor by itself after a failure.
  bool _near(ScrollMetrics m, int depth) {
    // A list that cannot scroll is [_fillShort]'s, which counts the pages.
    if (depth != 0 || m.axis != Axis.vertical || m.maxScrollExtent <= 0 || _filter.isNotEmpty) return false;
    final genre = radioGenreProvider(_key);
    if (m.extentAfter < _ahead * kRadioRowHeight && ref.read(genre).value?.moreError == null) {
      ref.read(genre.notifier).loadMore();
    }
    return false;
  }

  /// A list too short to scroll sends no notification: after the frame, the next page is asked here.
  void _fillShort() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients || _filter.isNotEmpty || _scroll.position.maxScrollExtent > 0) return;
    final genre = radioGenreProvider(_key);
    final g = ref.read(genre).value;
    if (g == null || g.loadingMore || g.finished || g.moreError != null || _auto >= _shortPages) return;
    _auto++;
    ref.read(genre.notifier).loadMore();
  });

  @override
  Widget build(BuildContext context) {
    final name = radioGenreLabel(context.l10n, widget.tag);
    final key = (tag: widget.tag, countryCode: ref.watch(radioOnlyCountryProvider));
    if (key != _filled) {
      _filled = key;
      _auto = 0;
    }
    final genre = radioGenreProvider(key);
    return Scaffold(
      appBar: CcAppBar(contentWidth: PageFrame.maxWidth, title: name),
      body: PageFrame(
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: (n) => _near(n.metrics, n.depth),
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (n) => _near(n.metrics, n.depth),
            child: CustomScrollView(
              controller: _scroll,
              slivers: [
                PageSearchSliver(
                  child: PageSearchBar(
                    controller: _controller,
                    focusNode: _focus,
                    name: name,
                    onQuery: (q) => setState(() => _filter = q),
                  ),
                ),
                ...clipUnderPinned([
                  const SliverToBoxAdapter(child: OfflineRow()),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: CcDims.margin),
                      child: Align(alignment: AlignmentDirectional.centerStart, child: RadioOnlyCountryChip()),
                    ),
                  ),
                  ..._stations(context, ref.watch(genre), genre, name),
                  SliverToBoxAdapter(child: SizedBox(height: CcDims.gap24 + context.dockInset)),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _stations(
    BuildContext context,
    AsyncValue<GenreStations> value,
    AsyncNotifierProvider<RadioGenreNotifier, GenreStations> genre,
    String name,
  ) {
    final l = context.l10n;
    return value.when(
      // «Riprova» shows the skeleton at once: no second tap, no second request.
      skipLoadingOnRefresh: false,
      loading: () => const [SliverToBoxAdapter(child: Skeleton.list(rows: 8))],
      error: (_, _) => [
        SliverToBoxAdapter(
          child: ErrorState(message: l.radioLoadFailed, onRetry: () => ref.invalidate(genre)),
        ),
      ],
      data: (g) {
        _fillShort();
        final shown = filterByText(g.stations, _filter, (RadioStation s) => [s.name]);
        return [
          if (shown.isEmpty && (g.finished || _filter.isNotEmpty))
            RadioMessage(l.radioNoResults)
          else
            StationsSliver(stations: shown, queue: g.stations, listName: name),
          SliverToBoxAdapter(child: _more(context, g, genre)),
        ];
      },
    );
  }

  /// Under the list: loading, failed with «Riprova», «Carica altre» or nothing.
  Widget _more(BuildContext context, GenreStations g, AsyncNotifierProvider<RadioGenreNotifier, GenreStations> genre) {
    final l = context.l10n;
    void load() => ref.read(genre.notifier).loadMore();
    if (g.loadingMore) return const Skeleton.list(rows: 1);
    if (g.moreError != null) return ErrorState(message: l.radioLoadMoreFailed, onRetry: load);
    if (g.finished) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
      child: OutlinedButton(
        key: const ValueKey('radio-more'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(CcDims.gap48)),
        onPressed: load,
        child: Text(l.radioLoadMore),
      ),
    );
  }
}
