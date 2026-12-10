import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/cc_search_field.dart';

/// Search field of a playlist page; [resultsCount] is shown while searching.
class PlaylistSearchHeader extends StatelessWidget {
  const PlaylistSearchHeader({
    super.key,
    required this.controller,
    required this.onQuery,
    this.resultsCount,
  });

  final TextEditingController controller;
  final ValueChanged<String> onQuery;
  final int? resultsCount;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CcSearchField(controller: controller, hint: l.searchHint, onQuery: onQuery),
        if (resultsCount != null)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: CcDims.gap8),
              child: Text(
                l.resultsCount(resultsCount!),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.cc.textMuted),
              ),
            ),
          ),
      ],
    );
  }
}
