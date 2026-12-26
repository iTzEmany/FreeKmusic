import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/artist_key.dart' show matchKey;
import '../../../../core/daylist/daylist_slots.dart';
import '../../../../core/daylist/mood_table.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/daylist_providers.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/cc_app_bar.dart';
import '../../daylist/daylist_labels.dart';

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

  Widget _genres(DaylistSlot s, List<String> tableGenres, {required bool prefer}) {
    final key = prefer ? 'prefer' : 'avoid';
    return _GenreChips(
      prefer: prefer,
      slot: s,
      tableGenres: tableGenres,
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
    final table = ref.watch(moodTableProvider);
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
          _genres(s, table.genres, prefer: true),
          _GroupTitle(l.daylistAvoid),
          _genres(s, table.genres, prefer: false),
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
class _GenreChips extends StatelessWidget {
  const _GenreChips({
    required this.prefer,
    required this.slot,
    required this.tableGenres,
    required this.pickerOpen,
    required this.onTogglePicker,
    required this.onPicked,
    required this.onUpdate,
  });

  final bool prefer;
  final DaylistSlot slot;
  final List<String> tableGenres;
  final bool pickerOpen;
  final VoidCallback onTogglePicker;
  final VoidCallback onPicked;
  final void Function(Set<String>) onUpdate;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final s = slot;
    final chosen = prefer ? s.prefer : s.avoid;
    final key = prefer ? 'prefer' : 'avoid';
    final taken = {for (final g in {...s.prefer, ...s.avoid}) matchKey(g)};
    final pool = [
      for (final g in tableGenres)
        if (!taken.contains(matchKey(g))) g,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: CcDims.gap8,
            runSpacing: CcDims.gap4,
            children: [
              for (final g in chosen)
                Semantics(
                  button: true,
                  excludeSemantics: true,
                  label: prefer
                      ? l.daylistRemovePrefer(genreDisplay(g))
                      : l.daylistRemoveAvoid(genreDisplay(g)),
                  onTap: () => onUpdate({...chosen}..remove(g)),
                  child: ActionChip(
                    key: ValueKey('daylist-$key-$g'),
                    label: Text(genreDisplay(g)),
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
          if (pickerOpen)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap8),
              child: Wrap(
                spacing: CcDims.gap8,
                runSpacing: CcDims.gap4,
                children: [
                  for (final g in pool)
                    Semantics(
                      button: true,
                      excludeSemantics: true,
                      label: l.daylistAddNamed(genreDisplay(g)),
                      onTap: () {
                        onUpdate({...chosen, g});
                        onPicked();
                      },
                      child: ActionChip(
                        key: ValueKey('daylist-pick-$g'),
                        label: Text(genreDisplay(g)),
                        onPressed: () {
                          onUpdate({...chosen, g});
                          onPicked();
                        },
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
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
