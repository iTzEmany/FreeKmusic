import 'package:material_ui/material_ui.dart';

import '../../data/sort_spec.dart';
import '../../l10n/l10n_ext.dart';
import '../theme/tokens.dart';
import 'sort_sheet.dart';

/// Above a list: the count on the left, «Ordina per …» on the right; the
/// button goes to a second line when the two do not fit.
class SortBar extends StatelessWidget {
  const SortBar({
    super.key,
    required this.countLabel,
    required this.screen,
    required this.sort,
    required this.onChanged,
    this.trailing = const [],
    this.start = CcDims.margin,
  });

  final String countLabel;
  final ListScreen screen;
  final SortSpec sort;
  final ValueChanged<SortSpec> onChanged;

  /// Controls after the sort button (the Library's view switches).
  final List<Widget> trailing;

  /// Space before the count.
  final double start;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    void pick() => showSortSheet(context: context, screen: screen, selected: sort, onChanged: onChanged);
    final button = Semantics(
      button: true,
      label: [
        '${l.sortBy}: ${sortKeyName(l, sort.key, screen)}',
        if (sort.key != SortKey.personal) sortDirectionName(l, sort.key, sort.ascending),
      ].join(', '),
      onTap: pick,
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('sort-button'),
        onTap: pick,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          // No side padding: on a second line it starts where the count does,
          // and the default choice fits one line at 360 dp.
          child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.swap_vert_rounded, size: 20, color: cc.textMuted),
                const SizedBox(width: CcDims.gap8),
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '${l.sortBy} ', style: TextStyle(color: cc.textMuted)),
                        TextSpan(text: sortSpecName(l, sort, screen)),
                      ],
                    ),
                    style: theme.labelLarge,
                  ),
                ),
              ],
            ),
        ),
      ),
    );
    return Padding(
      // The view switches bring their own air on the right.
      padding: EdgeInsets.fromLTRB(start, 0, trailing.isEmpty ? CcDims.margin : CcDims.gap4, 0),
      child: Row(
        // On two lines the switches stay with the sort button, the lower one.
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: CcDims.gap8,
              children: [
                // Inside the 48 dp of one line; on two, the air under what is above.
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
                  child: Text(countLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.bodyMedium),
                ),
                button,
              ],
            ),
          ),
          ...trailing,
        ],
      ),
    );
  }
}
