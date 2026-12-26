import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/podcast_repository.dart' show PodcastSummary;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/podcast_discover_providers.dart';
import '../../../providers/podcast_providers.dart';
import '../../../providers/ui_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/offline_row.dart';
import '../podcast/podcast_discover_widgets.dart';
import 'search_section_bar.dart';

/// Search › Podcast: by name, or the chart by genre. Nothing is asked until the
/// section is on screen; once hidden, Riverpod pauses what it watches (D-1108).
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
  bool _seen = false;
  String _query = '';
  String? _genreId;

  @override
  Widget build(BuildContext context) {
    _seen = _seen || TickerMode.valuesOf(context).enabled;
    return SearchPage(
      title: widget.title,
      head: [
        SearchHead(
          bar: widget.bar,
          oneRow: widget.oneRow,
          field: PageSearchBar(
            controller: ref.watch(searchControllerProvider(SearchSection.podcast)),
            focusNode: ref.watch(searchFocusProvider(SearchSection.podcast)),
            hint: context.l10n.podcastSearchHint,
            onQuery: (q) => setState(() => _query = q),
          ),
        ),
        if (_seen) const OfflineRow(),
      ],
      body: _seen ? _list() : const SizedBox.shrink(),
    );
  }

  Widget _list() {
    final subs = PodcastSubscriptions(ref.watch(podcastsProvider).value ?? const <PodcastSummary>[]);
    return ListView(
      padding: EdgeInsets.zero.withDock(context),
      children: [
        ..._query.isNotEmpty
            ? podcastSearchList(context, ref, _query, subs)
            : podcastDiscoverList(
                context,
                ref,
                subs,
                genreId: _genreId,
                onGenre: (id) => setState(() => _genreId = id),
              ),
        const SizedBox(height: CcDims.gap24),
      ],
    );
  }
}
