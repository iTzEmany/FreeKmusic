import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/track_kinds.dart' show LibraryFilter;
import '../../data/sort_spec.dart' show ListScreen;
import '../../l10n/l10n_ext.dart';
import '../../providers/library_providers.dart';
import '../theme/tokens.dart';
import 'segmented_blocks.dart';

/// «Tutti / Sul dispositivo / In streaming» on top of Brani, Album and Artisti (D-596).
class LibraryFilterBar extends ConsumerWidget {
  const LibraryFilterBar({super.key, required this.screen});

  final ListScreen screen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return ChoiceBar<LibraryFilter>(
      label: l.libraryFilterLabel,
      names: {
        LibraryFilter.all: l.showAll,
        LibraryFilter.device: l.storageModeDevice,
        LibraryFilter.stream: l.storageModeStream,
      },
      selected: ref.watch(libraryFilterProvider(screen)),
      onChanged: ref.read(libraryFilterProvider(screen).notifier).set,
    );
  }
}

/// One choice among a few, above a list.
class ChoiceBar<T> extends StatelessWidget {
  const ChoiceBar({super.key, required this.label, required this.names, required this.selected, required this.onChanged});

  /// Said to the screen reader for the group.
  final String label;
  final Map<T, String> names;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    // Wide: chips as wide as their text, like the other chips (F-108).
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    return Semantics(
      container: true,
      label: label,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          CcDims.margin,
          0,
          CcDims.margin,
          CcDims.gap8,
        ),
        child: wide
            ? Align(
                alignment: AlignmentDirectional.centerStart,
                child: Wrap(
                  spacing: CcDims.gap8,
                  runSpacing: CcDims.gap4,
                  children: [
                    for (final e in names.entries)
                      ChoiceChip(
                        label: Text(e.value),
                        selected: selected == e.key,
                        onSelected: (_) => onChanged(e.key),
                      ),
                  ],
                ),
              )
            : SegmentedBlocks<T>(
                items: [for (final e in names.entries) BlockItem(value: e.key, label: e.value)],
                selected: selected,
                onChanged: onChanged,
              ),
      ),
    );
  }
}
