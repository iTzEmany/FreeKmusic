import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/artist_key.dart' show matchKey;
import '../../../../core/daylist/daylist_slots.dart';
import '../../../../core/daylist/mood_table.dart';
import '../../../../data/db/app_database.dart' show GenreRule;
import '../../../../data/repositories/genre_pick_repository.dart' show GenreCount;
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/daylist_providers.dart';
import '../../../../providers/genre_list_providers.dart';
import '../../../../services/daylist/daylist_taste.dart' show genreNames;
import '../../../theme/tokens.dart';
import '../../../widgets/cc_app_bar.dart';
import '../../daylist/daylist_labels.dart';
import 'daylist_genre_tree.dart';

/// One slot: switch, start hour (1 h steps within [DaylistConfig.canStart]),
/// genres to prefer or avoid, moods, share of suggestions, reset of the slot.
class DaylistSlotEditor extends ConsumerStatefulWidget {
  const DaylistSlotEditor(this.index, {super.key});

  final int index;

  @override
  ConsumerState<DaylistSlotEditor> createState() => _DaylistSlotEditorState();
}

class _DaylistSlotEditorState extends ConsumerState<DaylistSlotEditor> {
  /// Which genre picker is open: 'prefer', 'avoid' or null.
  String? _picker;

  /// The share while the slider is dragged; written on release.
  double? _share;

  int get _i => widget.index;

  void _set(DaylistSlot s) =>
      ref.read(daylistConfigProvider.notifier).setSlot(_i, s);

  Widget _genres(DaylistSlot s, {required bool prefer}) {
    final key = prefer ? 'prefer' : 'avoid';
    return _GenreChips(
      prefer: prefer,
      slot: s,
      pickerOpen: _picker == key,
      onTogglePicker: () => setState(() => _picker = _picker == key ? null : key),
      onPicked: () => setState(() => _picker = null),
      onUpdate: (v) =>
          _set(prefer ? s.copyWith(prefer: v) : s.copyWith(avoid: v)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cfg = ref.watch(daylistConfigProvider);
    final s = cfg.slots[_i];
    return Scaffold(
      appBar: CcAppBar(compactTitle: true, title: daylistSlotName(l, _i)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: CcDims.gap24).withDock(context),
        children: [
          SwitchListTile(
            key: const ValueKey('daylist-editor-switch'),
            title: Text(l.daylistSlotSwitch),
            subtitle: Text(
              s.enabled
                  ? l.daylistRegenAt(daylistHour(s.startHour))
                  : l.daylistNoCard,
            ),
            value: s.enabled,
            onChanged: (v) => _set(s.copyWith(enabled: v)),
          ),
          _StartHourTile(
            slot: s,
            end: cfg.slots[(_i + 1) % DaylistConfig.slotCount].startHour,
            canStart: (h) => cfg.canStart(_i, h),
            onMove: (by) {
              final h = (s.startHour + by + 24) % 24;
              if (cfg.canStart(_i, h)) {
                ref.read(daylistConfigProvider.notifier).setStart(_i, h);
              }
            },
          ),
          _GroupTitle(l.daylistPrefer),
          _genres(s, prefer: true),
          _GroupTitle(l.daylistAvoid),
          _genres(s, prefer: false),
          _GroupTitle(l.daylistMoods),
          _MoodChips(slot: s, onChanged: _set),
          _GroupTitle(l.daylistShare),
          _ShareSection(
            share: _share ?? s.sharePercent.toDouble(),
            onDrag: (v) => setState(() => _share = v),
            onEnd: (v) {
              _set(s.copyWith(sharePercent: v.round()));
              setState(() => _share = null);
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(CcDims.gap8, CcDims.gap8, 0, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const ValueKey('daylist-reset-slot'),
                onPressed: () {
                  final d = DaylistConfig.defaults().slots[_i];
                  _set(
                    d.copyWith(
                      startHour: cfg.canStart(_i, d.startHour)
                          ? d.startHour
                          : s.startHour,
                    ),
                  );
                },
                child: Text(l.daylistResetSlot),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      CcDims.margin,
      CcDims.gap20,
      CcDims.margin,
      CcDims.gap8,
    ),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _StartHourTile extends StatelessWidget {
  const _StartHourTile({
    required this.slot,
    required this.end,
    required this.canStart,
    required this.onMove,
  });

  final DaylistSlot slot;
  final int end;
  final bool Function(int hour) canStart;
  final void Function(int by) onMove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = slot;
    return ListTile(
      title: Text(l.daylistStartsAt),
      subtitle: Text(l.daylistEndsAt(daylistHour(end))),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const ValueKey('daylist-earlier'),
            tooltip: l.daylistEarlier,
            icon: const Icon(Icons.remove_rounded),
            onPressed: canStart((s.startHour + 23) % 24)
                ? () => onMove(-1)
                : null,
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              daylistHour(s.startHour),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            key: const ValueKey('daylist-later'),
            tooltip: l.daylistLater,
            icon: const Icon(Icons.add_rounded),
            onPressed: canStart((s.startHour + 1) % 24)
                ? () => onMove(1)
                : null,
          ),
        ],
      ),
    );
  }
}

/// The chosen genres of one list (prefer or avoid) plus its picker.
class _GenreChips extends ConsumerWidget {
  const _GenreChips({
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
    final table = ref.watch(moodTableProvider);
    final rules = ref.watch(genreRulesProvider).value ?? const <String, GenreRule>{};
    String label(String g) => daylistChoiceLabel(l, g, table, rules);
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
                  child: ActionChip(
                    key: ValueKey('daylist-$key-$g'),
                    label: Text(label(g)),
                    avatar: const Icon(Icons.close_rounded, size: 16),
                    side: prefer ? null : BorderSide(color: cc.error),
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
                  label: Text(l.daylistAdd),
                  avatar: const Icon(Icons.add_rounded, size: 16),
                  onPressed: onTogglePicker,
                ),
              ),
            ],
          ),
        ),
        if (pickerOpen) ..._picker(context, ref, table, rules),
      ],
    );
  }

  /// The big genres, each opening on a chip for itself and one per style not chosen yet.
  List<Widget> _picker(BuildContext context, WidgetRef ref, MoodTable table, Map<String, GenreRule> rules) {
    final l = context.l10n;
    final chosen = prefer ? slot.prefer : slot.avoid;
    final taken = {for (final g in {...slot.prefer, ...slot.avoid}) matchKey(g)};
    final library = ref.watch(genreListProvider).value ?? const <GenreCount>[];
    Widget? chip(String id, String name) {
      final of = genreNames(id, rules[id]?.name, table);
      if (of.names.any(taken.contains)) return null;
      // The name the mood table already uses, as the saved choices do.
      final saved = genreNames(id, null, table).known ?? of.all.first;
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

class _MoodChips extends StatelessWidget {
  const _MoodChips({required this.slot, required this.onChanged});

  final DaylistSlot slot;
  final void Function(DaylistSlot) onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = slot;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      child: Wrap(
        spacing: CcDims.gap8,
        runSpacing: CcDims.gap4,
        children: [
          for (final m in Mood.values)
            FilterChip(
              key: ValueKey('daylist-mood-${m.name}'),
              label: Text(daylistMoodName(l, m)),
              selected: s.moods.contains(m),
              onSelected: (v) => onChanged(
                s.copyWith(
                  moods: v ? {...s.moods, m} : ({...s.moods}..remove(m)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ShareSection extends StatelessWidget {
  const _ShareSection({
    required this.share,
    required this.onDrag,
    required this.onEnd,
  });

  final double share;
  final ValueChanged<double> onDrag;
  final ValueChanged<double> onEnd;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final suggested = (50 * share / 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(l.daylistShareFrom)),
              Text('${share.round()}%', style: text.titleMedium),
            ],
          ),
          Slider(
            key: const ValueKey('daylist-share'),
            semanticFormatterCallback: (v) => '${v.round()}%',
            min: 0,
            max: 100,
            divisions: 20,
            value: share,
            label: '${share.round()}%',
            onChanged: onDrag,
            onChangeEnd: onEnd,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              l.daylistShareSplit(50 - suggested, suggested),
              style: text.bodySmall?.copyWith(color: cc.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
