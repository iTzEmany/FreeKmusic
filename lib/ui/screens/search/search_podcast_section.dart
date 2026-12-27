import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/podcast_repository.dart' show PodcastSummary;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/podcast_discover_providers.dart';
import '../../../providers/podcast_providers.dart';
import '../../../providers/ui_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/offline_row.dart';
import '../podcast/podcast_category_screen.dart';
import '../podcast/podcast_chart_grid.dart';
import '../podcast/podcast_discover_widgets.dart';
import 'search_section_bar.dart';

/// Search › Podcast: by name, or the charts and categories. Nothing is asked until
/// the section is on screen; once hidden, Riverpod pauses what it watches (D-1108).
class SearchPodcastSection extends ConsumerStatefulWidget {
  const SearchPodcastSection({super.key, this.title, required this.bar, required this.oneRow});

  /// See [SearchPage] and [SearchHead].
  final Widget? title;
  final Widget? bar;
  final bool oneRow;

  @override
  ConsumerState<SearchPodcastSection> createState() => _SearchPodcastSectionState();
}

class _SearchPodcastSectionState extends ConsumerState<SearchPodcastSection> {
  // Shared with the shell, which clears it when Search is left.
  late final _controller = ref.read(searchControllerProvider(SearchSection.podcast));
  bool _seen = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    // A text sent here before this section was ever built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyPrefill(ref.read(podcastPrefillProvider));
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    super.dispose();
  }

  /// A text written by code is not reported by the field: empty it, and the results go.
  void _onTextChanged() {
    if (_controller.text.isEmpty && _query.isNotEmpty) setState(() => _query = '');
  }

  /// «Cerca «x» in Podcast» from Library: runs the text.
  void _applyPrefill(String? text) {
    if (text == null || text.trim().isEmpty) return;
    ref.read(podcastPrefillProvider.notifier).set(null);
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
    setState(() => _query = text.trim());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(podcastPrefillProvider, (_, next) => _applyPrefill(next));
    _seen = _seen || TickerMode.valuesOf(context).enabled;
    return SearchPage(
      title: widget.title,
      head: [
        SearchHead(
          bar: widget.bar,
          oneRow: widget.oneRow,
          field: PageSearchBar(
            controller: _controller,
            focusNode: ref.watch(searchFocusProvider(SearchSection.podcast)),
            hint: context.l10n.podcastSearchHint,
            onQuery: (q) => setState(() => _query = q),
          ),
        ),
        if (_seen) const OfflineRow(),
      ],
      body: !_seen
          ? const SizedBox.shrink()
          : _query.isEmpty
          ? PodcastChartView(onGenre: (g) => ShellNav.open<void>(context, PodcastCategoryScreen(genre: g)))
          : _results(),
    );
  }

  Widget _results() {
    final subs = PodcastSubscriptions(ref.watch(podcastsProvider).value ?? const <PodcastSummary>[]);
    return ListView(
      padding: EdgeInsets.zero.withDock(context),
      children: [...podcastSearchList(context, ref, _query, subs), const SizedBox(height: CcDims.gap24)],
    );
  }
}
