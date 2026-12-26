import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/nav_providers.dart';
import '../../../providers/ui_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/activity_button.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/tab_header.dart';
import '../youtube/online_results.dart' show showLegalInfo;
import 'search_music_section.dart';
import 'search_podcast_section.dart';
import 'search_radio_section.dart';
import 'search_section_bar.dart';

/// The Search tab: Musica, Podcast and Radio, each with its own field. The
/// sections stay alive while the tab is open, so text and scroll survive a
/// switch. Without Music (lite) only the last two exist.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  // The one row of buttons follows the section on screen, keeping its focus.
  final _bar = GlobalKey();

  void _select(SearchSection s) {
    // The field left behind must not keep the keyboard.
    ref.read(searchFocusProvider(ref.read(searchSectionProvider))).unfocus();
    ref.read(searchSectionProvider.notifier).set(s);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final selected = ref.watch(searchSectionProvider);
    final sections = [
      if (ref.watch(searchHasMusicProvider)) SearchSection.music,
      SearchSection.podcast,
      SearchSection.radio,
    ];
    final bar = SearchSectionBar(key: _bar, sections: sections, selected: selected, onSelect: _select);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PageFrame(
        child: Column(
          children: [
            TabHeader(
              l.navSearch,
              beside: IconButton(
                tooltip: l.ytInfoTooltip,
                icon: const Icon(Icons.info_outline_rounded),
                onPressed: () => showLegalInfo(context),
              ),
              actions: const [ActivityButton()],
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  // Large text needs the whole width for each of the two.
                  final oneRow = box.maxWidth >= CcDims.searchOneRow && MediaQuery.textScalerOf(context).scale(1) < 1.5;
                  return IndexedStack(
                    index: sections.indexOf(selected),
                    sizing: StackFit.expand,
                    children: [
                      for (final s in sections)
                        TickerMode(
                          key: ValueKey(s),
                          enabled: s == selected,
                          child: _section(s, s == selected ? bar : null, oneRow),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(SearchSection s, Widget? bar, bool oneRow) => switch (s) {
    SearchSection.music => SearchMusicSection(bar: bar, oneRow: oneRow),
    SearchSection.podcast => SearchPodcastSection(bar: bar, oneRow: oneRow),
    SearchSection.radio => SearchRadioSection(bar: bar, oneRow: oneRow),
  };
}
