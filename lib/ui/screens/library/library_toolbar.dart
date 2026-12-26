import 'package:material_ui/material_ui.dart';

import '../../../data/sort_spec.dart';
import '../../../data/repositories/library_entries.dart';
import '../../../data/settings/list_sorts.dart';
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';
import '../../widgets/sort_bar.dart';

/// Under the blocks: the count and «Ordina per», then the list/grid toggle.
class LibraryToolbar extends StatelessWidget {
  const LibraryToolbar({
    super.key,
    required this.countLabel,
    required this.sort,
    this.kind,
    required this.grid,
    required this.onSort,
    required this.onToggleGrid,
    this.density = 1,
    this.onDensity,
  });

  final String countLabel;
  final SortSpec sort;

  /// The tab shown: each has its own criteria.
  final LibraryKind? kind;
  final bool grid;
  final ValueChanged<SortSpec> onSort;
  final VoidCallback onToggleGrid;

  /// Grid density 0..2 (S, M, L); the control shows only on a wide screen with
  /// the grid on and an [onDensity] given.
  final int density;
  final ValueChanged<int>? onDensity;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SortBar(
      countLabel: countLabel,
      screen: libraryScreenOf(kind),
      sort: sort,
      onChanged: onSort,
      trailing: [
        if (grid &&
            onDensity != null &&
            MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint)
          SegmentedButton<int>(
            key: const ValueKey('library-density'),
            showSelectedIcon: false,
            style: const ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size(48, 48)),
            ),
            segments: [
              for (final (i, t, name) in [
                (0, 'S', l.densitySmall),
                (1, 'M', l.densityMedium),
                (2, 'L', l.densityLarge),
              ])
                ButtonSegment(
                  value: i,
                  label: Semantics(label: name, excludeSemantics: true, child: Text(t)),
                  tooltip: l.viewDensity,
                ),
            ],
            selected: {density},
            onSelectionChanged: (v) => onDensity!(v.first),
          ),
        IconButton(
          tooltip: grid ? l.viewAsList : l.viewAsGrid,
          icon: Icon(
            grid ? Icons.view_list_rounded : Icons.grid_view_rounded,
          ),
          onPressed: onToggleGrid,
        ),
      ],
    );
  }
}
