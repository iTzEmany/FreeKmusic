import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/ui_providers.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/empty_state.dart';
import 'search_section_bar.dart';

/// Search › Podcast: its own field, no network yet (265.5 brings the discovery here).
class SearchPodcastSection extends ConsumerWidget {
  const SearchPodcastSection({super.key, required this.bar, required this.oneRow});

  /// See [SearchHead].
  final Widget? bar;
  final bool oneRow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hint = context.l10n.podcastSearchHint;
    return Column(
      children: [
        SearchHead(
          bar: bar,
          oneRow: oneRow,
          field: PageSearchBar(
            controller: ref.watch(searchControllerProvider(SearchSection.podcast)),
            focusNode: ref.watch(searchFocusProvider(SearchSection.podcast)),
            hint: hint,
          ),
        ),
        Expanded(child: SingleChildScrollView(child: EmptyState(icon: Icons.mic_none_rounded, message: hint))),
      ],
    );
  }
}
