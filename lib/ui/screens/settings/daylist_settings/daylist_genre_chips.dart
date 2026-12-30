import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/artist_key.dart' show matchKey;
import '../../../../core/daylist/daylist_slots.dart';
import '../../../../data/db/app_database.dart' show GenreRule;
import '../../../../data/repositories/genre_pick_repository.dart' show GenreCount;
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/genre_list_providers.dart';
import '../../../../services/daylist/daylist_taste.dart' show genreNames;
import '../../../theme/tokens.dart';
import '../../daylist/daylist_labels.dart';
import 'daylist_genre_tree.dart';

/// The chosen genres of one list (prefer or avoid) plus its picker.
class DaylistGenreChips extends ConsumerWidget {
  const DaylistGenreChips({
    super.key,
    required this.prefer,
    required this.slot,
    required this.pickerOpen,
    required this.onTogglePicker,
    required this.onPicked,
    required this.onUpdate,
  });

  final bool prefer;
  final DaylistSlot slot;
  final bool pickerOpen;
  final VoidCallback onTogglePicker;
  final VoidCallback onPicked;
  final void Function(Set<String>) onUpdate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final s = slot;
    final chosen = prefer ? s.prefer : s.avoid;
    final key = prefer ? 'prefer' : 'avoid';
    final rules = ref.watch(genreRulesProvider).value ?? const <String, GenreRule>{};
    String label(String g) => daylistChoiceLabel(l, g, rules);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
          child: Wrap(
            spacing: CcDims.gap8,
            runSpacing: CcDims.gap4,
            children: [
              for (final g in chosen)
                Semantics(
                  button: true,
                  excludeSemantics: true,
                  label: prefer
                      ? l.daylistRemovePrefer(label(g))
                      : l.daylistRemoveAvoid(label(g)),
                  onTap: () => onUpdate({...chosen}..remove(g)),
                  child: prefer
                      ? FilterChip(
                          key: ValueKey('daylist-$key-$g'),
                          label: Text(label(g)),
                          selected: true,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) => onUpdate({...chosen}..remove(g)),
                        )
                      : InputChip(
                          key: ValueKey('daylist-$key-$g'),
                          label: Text(label(g)),
                          deleteIcon: Icon(Icons.close_rounded, size: CcDims.gap16, color: cc.error),
                          deleteButtonTooltipMessage: '',
                          backgroundColor: Colors.transparent,
                          side: BorderSide(color: cc.error),
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onDeleted: () => onUpdate({...chosen}..remove(g)),
                          onPressed: () => onUpdate({...chosen}..remove(g)),
                        ),
                ),
              Semantics(
                button: true,
                excludeSemantics: true,
                label: prefer ? l.daylistAddPrefer : l.daylistAddAvoid,
                onTap: onTogglePicker,
                child: ActionChip(
                  key: ValueKey('daylist-add-$key'),
                  label: Text(prefer ? l.daylistAdd : l.daylistAvoidChip),
                  avatar: const Icon(Icons.add_rounded, size: CcDims.gap16),
                  backgroundColor: Colors.transparent,
                  side: BorderSide(color: cc.textFaint),
                  onPressed: onTogglePicker,
                ),
              ),
            ],
          ),
        ),
        if (pickerOpen) ..._picker(context, ref, rules),
      ],
    );
  }

  /// The big genres, each opening on a chip for itself and one per style not chosen yet.
  List<Widget> _picker(BuildContext context, WidgetRef ref, Map<String, GenreRule> rules) {
    final l = context.l10n;
    final chosen = prefer ? slot.prefer : slot.avoid;
    final taken = {for (final g in {...slot.prefer, ...slot.avoid}) matchKey(g)};
    final library = ref.watch(genreListProvider).value ?? const <GenreCount>[];
    Widget? chip(String id, String name) {
      final of = genreNames(id, rules[id]?.name);
      if (of.names.any(taken.contains)) return null;
      // Saved without the user's rename, as the older choices were.
      final saved = genreNames(id, null).saved;
      void pick() {
        onUpdate({...chosen, saved});
        onPicked();
      }

      return Semantics(
        button: true,
        excludeSemantics: true,
        label: l.daylistAddNamed(name),
        onTap: pick,
        child: ActionChip(key: ValueKey('daylist-pick-$saved'), label: Text(name), onPressed: pick),
      );
    }

    return [
      for (final g in daylistGenreTree(l, rules, library))
        DaylistGenreAccordion(
          g,
          key: ValueKey('daylist-pick-group-${g.id}'),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
              child: Wrap(
                spacing: CcDims.gap8,
                runSpacing: CcDims.gap4,
                children: [?chip(g.id, g.name), for (final s in g.styles) ?chip(s.id, s.name)],
              ),
            ),
          ],
        ),
    ];
  }
}
