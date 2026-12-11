import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/artist_key.dart' show matchKey;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/daylist_providers.dart';
import '../../../core/daylist/daylist_slots.dart';
import '../../../core/daylist/mood_table.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/confirm.dart';
import '../daylist/daylist_labels.dart';
export 'daylist_settings/daylist_slot_editor.dart';
import 'daylist_settings/daylist_slot_editor.dart';

String _summary(BuildContext context, DaylistSlot s) => s.enabled
    ? context.l10n.daylistSlotSummary(
        s.prefer.take(3).map(genreDisplay).join(', '),
        s.sharePercent,
      )
    : context.l10n.daylistSlotOff;

/// Settings > Daylist: intro and the 8 slots (tap opens the editor, the
/// switch turns the slot on or off).
class DaylistSlotsTiles extends ConsumerWidget {
  const DaylistSlotsTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final cfg = ref.watch(daylistConfigProvider);
    final now = ref.watch(daylistProvider).value;
    return Column(
      children: [
        ListTile(
          title: Text(
            l.daylistIntro,
            style: text.bodyMedium?.copyWith(color: cc.textMuted),
          ),
        ),
        for (var i = 0; i < DaylistConfig.slotCount; i++)
          _slotRow(
            context,
            ref,
            cfg,
            i,
            warn: now != null && now.slotIndex == i && now.result.tooFew,
          ),
      ],
    );
  }

  Widget _slotRow(
    BuildContext context,
    WidgetRef ref,
    DaylistConfig cfg,
    int i, {
    required bool warn,
  }) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final s = cfg.slots[i];
    final name = daylistSlotName(l, i);
    final time = daylistHour(s.startHour);
    void open() => ShellNav.open<void>(context, DaylistSlotEditor(i));
    final short = warn && s.enabled;
    final label = l.daylistSlotRowLabel(name, _summary(context, s), time);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            excludeSemantics: true,
            label: short ? '$label, ${l.daylistTooFewWarn}' : label,
            onTap: open,
            child: InkWell(
              key: ValueKey('daylist-slot-$i'),
              onTap: open,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: CcDims.margin,
                    vertical: CcDims.gap8,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: Text(
                          time,
                          style: text.titleSmall?.copyWith(
                            color: cc.accentSoft,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: text.bodyLarge),
                            Text(
                              _summary(context, s),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: cc.textMuted,
                              ),
                            ),
                            // D-473: the slot of the moment, when it has too few songs.
                            if (short)
                              Text(
                                l.daylistTooFewWarn,
                                style: text.bodySmall?.copyWith(
                                  color: cc.error,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: CcDims.gap12),
          child: Semantics(
            label: s.enabled
                ? l.daylistSwitchOn(name)
                : l.daylistSwitchOff(name),
            child: Switch(
              key: ValueKey('daylist-switch-$i'),
              value: s.enabled,
              onChanged: (v) => ref
                  .read(daylistConfigProvider.notifier)
                  .setSlot(i, s.copyWith(enabled: v)),
            ),
          ),
        ),
      ],
    );
  }
}

/// Genre-to-mood entry and the reset of everything (with a confirmation).
class DaylistExtraTiles extends ConsumerWidget {
  const DaylistExtraTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    return Column(
      children: [
        ListTile(
          title: Text(l.daylistMoodTable),
          subtitle: Text(l.daylistMoodTableSub),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () =>
              ShellNav.open<void>(context, const DaylistMoodTableScreen()),
        ),
        ListTile(
          leading: Icon(Icons.restart_alt_rounded, color: cc.danger),
          title: Text(l.daylistResetAll, style: TextStyle(color: cc.danger)),
          onTap: () async {
            final ok = await showConfirm(
              context,
              title: l.daylistResetTitle,
              body: l.daylistResetBody,
              confirmLabel: l.daylistResetGo,
              destructive: true,
            );
            if (!ok) return;
            ref.read(daylistConfigProvider.notifier).reset();
            ref.read(moodTableProvider.notifier).reset();
          },
        ),
      ],
    );
  }
}

/// Genre to mood table with a search; a tap on a mood adds or removes it.
class DaylistMoodTableScreen extends ConsumerStatefulWidget {
  const DaylistMoodTableScreen({super.key});

  @override
  ConsumerState<DaylistMoodTableScreen> createState() =>
      _DaylistMoodTableScreenState();
}

class _DaylistMoodTableScreenState
    extends ConsumerState<DaylistMoodTableScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final table = ref.watch(moodTableProvider);
    final all = table.genres;
    final q = matchKey(_q);
    final shown = [
      for (final g in all)
        if (g.contains(q)) g,
    ];
    return Scaffold(
      appBar: CcAppBar(title: l.daylistMoodTable),
      body: ListView(
        padding: const EdgeInsets.only(bottom: CcDims.gap24).withDock(context),
        children: [
          Padding(
            padding: const EdgeInsets.all(CcDims.margin),
            child: Text(
              l.daylistMoodHelp,
              style: text.bodyMedium?.copyWith(color: cc.textMuted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
            child: TextField(
              key: const ValueKey('daylist-genre-search'),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: l.daylistGenreSearch,
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CcDims.margin,
              CcDims.gap8,
              CcDims.margin,
              CcDims.gap4,
            ),
            child: Text(
              l.daylistGenreCount(shown.length, all.length),
              style: text.bodySmall?.copyWith(color: cc.textMuted),
            ),
          ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.all(CcDims.margin),
              child: Text(
                l.daylistNoGenre(_q.trim()),
                style: text.bodyMedium?.copyWith(color: cc.textMuted),
              ),
            ),
          for (final g in shown) _genreBox(context, g, table.moodsOf(g)),
        ],
      ),
    );
  }

  Widget _genreBox(BuildContext context, String g, Set<Mood> moods) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: CcDims.margin,
        vertical: CcDims.gap8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(genreDisplay(g), style: text.titleSmall)),
              Text(
                moods.isEmpty
                    ? l.daylistNoMood
                    : l.daylistMoodCount(moods.length),
                style: text.bodySmall?.copyWith(color: context.cc.textMuted),
              ),
            ],
          ),
          Wrap(
            spacing: CcDims.gap8,
            runSpacing: CcDims.gap4,
            children: [
              for (final m in Mood.values)
                Semantics(
                  label: l.daylistGenreMoodLabel(
                    genreDisplay(g),
                    daylistMoodName(l, m),
                  ),
                  excludeSemantics: true,
                  child: FilterChip(
                    key: ValueKey('daylist-genre-$g-${m.name}'),
                    label: Text(daylistMoodName(l, m)),
                    selected: moods.contains(m),
                    onSelected: (v) => ref
                        .read(moodTableProvider.notifier)
                        .setMoods(
                          g,
                          v ? {...moods, m} : ({...moods}..remove(m)),
                        ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
