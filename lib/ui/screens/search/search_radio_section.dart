import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/ui_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/offline_row.dart';
import '../../shell/shell_nav.dart';
import '../radio/radio_genre_screen.dart';
import '../radio/radio_sections.dart';
import 'search_section_bar.dart';

/// Search › Radio: by name, near you, the most listened and the genres. Nothing is
/// asked until the section is on screen; once hidden, Riverpod pauses what it
/// watches (D-1108). The region sheet opens only from «Vicino a me».
class SearchRadioSection extends ConsumerStatefulWidget {
  const SearchRadioSection({super.key, this.title, required this.bar, required this.oneRow});

  /// See [SearchPage] and [SearchHead].
  final Widget? title;
  final Widget? bar;
  final bool oneRow;

  @override
  ConsumerState<SearchRadioSection> createState() => _SearchRadioSectionState();
}

class _SearchRadioSectionState extends ConsumerState<SearchRadioSection> {
  bool _seen = false;
  String _query = '';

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
            controller: ref.watch(searchControllerProvider(SearchSection.radio)),
            focusNode: ref.watch(searchFocusProvider(SearchSection.radio)),
            hint: context.l10n.radioSearchHint,
            debounce: CcTiming.radioDebounce,
            onQuery: (q) => setState(() => _query = q),
          ),
        ),
        if (_seen) const OfflineRow(),
      ],
      body: _seen ? _list(context) : const SizedBox.shrink(),
    );
  }

  Widget _list(BuildContext context) => CustomScrollView(
    slivers: [
      if (_query.length >= 2)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: CcDims.margin),
            child: Align(alignment: AlignmentDirectional.centerStart, child: RadioOnlyCountryChip()),
          ),
        ),
      ...radioDiscoverSlivers(
        query: _query,
        onGenre: (t) => ShellNav.open<void>(context, RadioGenreScreen(tag: t)),
      ),
      SliverToBoxAdapter(child: SizedBox(height: CcDims.gap24 + context.dockInset)),
    ],
  );
}
