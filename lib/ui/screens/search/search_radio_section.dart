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
  // Shared with the shell, which clears it when Search is left.
  late final _controller = ref.read(searchControllerProvider(SearchSection.radio));
  bool _seen = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    // A text sent here before this section was ever built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyPrefill(ref.read(radioPrefillProvider));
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

  /// «Cerca «x» in Radio» from Library: runs the text.
  void _applyPrefill(String? text) {
    if (text == null || text.trim().isEmpty) return;
    ref.read(radioPrefillProvider.notifier).set(null);
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
    setState(() => _query = text.trim());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(radioPrefillProvider, (_, next) => _applyPrefill(next));
    _seen = _seen || TickerMode.valuesOf(context).enabled;
    return SearchPage(
      title: widget.title,
      head: [
        SearchHead(
          bar: widget.bar,
          oneRow: widget.oneRow,
          field: PageSearchBar(
            controller: _controller,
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
      if (_query.length == 1) RadioMessage(context.l10n.radioSearchTooShort),
      ...radioDiscoverSlivers(
        query: _query,
        onGenre: (t) => ShellNav.open<void>(context, RadioGenreScreen(tag: t)),
      ),
      SliverToBoxAdapter(child: SizedBox(height: CcDims.gap24 + context.dockInset)),
    ],
  );
}
