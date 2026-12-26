import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/nav_providers.dart' show SearchSection;
import '../../../providers/ui_providers.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/empty_state.dart';
import 'search_section_bar.dart';

/// Search › Radio: its own field, no network yet (265.5 brings the discovery here).
class SearchRadioSection extends ConsumerWidget {
  const SearchRadioSection({super.key, required this.bar, required this.oneRow});

  /// See [SearchHead].
  final Widget? bar;
  final bool oneRow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hint = context.l10n.radioSearchHint;
    return Column(
      children: [
        SearchHead(
          bar: bar,
          oneRow: oneRow,
          field: PageSearchBar(
            controller: ref.watch(searchControllerProvider(SearchSection.radio)),
            focusNode: ref.watch(searchFocusProvider(SearchSection.radio)),
            hint: hint,
          ),
        ),
        Expanded(child: SingleChildScrollView(child: EmptyState(icon: Icons.radio_rounded, message: hint))),
      ],
    );
  }
}
