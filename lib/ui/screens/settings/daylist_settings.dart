import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/daylist_providers.dart';
import '../../../providers/genre_list_providers.dart';
import '../../../core/daylist/daylist_slots.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../daylist/daylist_labels.dart';
export 'daylist_settings/daylist_slot_editor.dart';
import 'daylist_settings/daylist_measure_card.dart';
import 'daylist_settings/daylist_slot_editor.dart';
import '../../../core/daylist/mood_table.dart';
import '../../../core/text_utils.dart';
import '../../../data/db/app_database.dart' show GenreRule;
import '../../../data/repositories/genre_pick_repository.dart' show GenreCount;
import '../../../services/daylist/daylist_taste.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/search_input_decoration.dart';
import 'daylist_settings/daylist_genre_tree.dart';

String _summary(BuildContext context, WidgetRef ref, DaylistSlot s) {
  if (!s.enabled) return context.l10n.daylistSlotOff;
  final table = ref.watch(moodTableProvider);
  final rules = ref.watch(genreRulesProvider).value ?? const {};
  return context.l10n.daylistSlotSummary(
    s.prefer.take(3).map((g) => daylistChoiceLabel(context.l10n, g, table, rules)).join(', '),
    s.sharePercent,
  );
}

/// Settings > Daylist: intro and the 8 slots (tap opens the editor, the
/// switch turns the slot on or off), then the measure card.
class DaylistSlotsTiles extends ConsumerWidget {
  const DaylistSlotsTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final cfg = ref.watch(daylistConfigProvider);
    final now = ref.watch(daylistProvider).value;
    final hourWidth = _hourWidth(context, cfg);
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
            hourWidth: hourWidth,
            warn: now != null && now.slotIndex == i && now.result.tooFew,
          ),
        const Divider(height: 1, indent: CcDims.gap16, endIndent: CcDims.gap16),
        const DaylistMeasureCard(),
      ],
    );
  }

  /// One column for every row: 56, or the widest start hour as the text is shown and a gap before the name.
  double _hourWidth(BuildContext context, DaylistConfig cfg) {
    var width = 56.0;
    for (final s in cfg.slots) {
      final painter = TextPainter(
        text: TextSpan(text: daylistHour(s.startHour), style: Theme.of(context).textTheme.titleSmall),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      width = math.max(width, painter.width.ceilToDouble() + CcDims.gap8);
      painter.dispose();
    }
    return width;
  }

  Widget _slotRow(
    BuildContext context,
    WidgetRef ref,
    DaylistConfig cfg,
    int i, {
    required double hourWidth,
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
    final label = l.daylistSlotRowLabel(name, _summary(context, ref, s), time);
    // Large text: the hour goes above the name and the summary is whole.
    final large = MediaQuery.textScalerOf(context).scale(10) >= 15;
    final hour = Text(time, maxLines: 1, softWrap: false, style: text.titleSmall?.copyWith(color: cc.accentSoft));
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
                      if (!large) SizedBox(width: hourWidth, child: hour),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (large) hour,
                            Text(name, style: text.bodyLarge),
                            Text(
                              _summary(context, ref, s),
                              maxLines: large ? null : 2,
                              overflow: large ? null : TextOverflow.ellipsis,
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

/// Opens the genre-to-mood table.
class DaylistMoodTile extends StatelessWidget {
  const DaylistMoodTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(context.l10n.daylistMoodTable),
    subtitle: Text(context.l10n.daylistMoodTableSub),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () => ShellNav.open<void>(context, const DaylistMoodTableScreen()),
  );
}

/// The reset of everything, with a confirmation.
class DaylistResetTile extends ConsumerWidget {
  const DaylistResetTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    return ListTile(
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
    );
  }
}

/// Genre to mood table with a search: big genres, each opening on its styles; a tap on a mood adds or removes it.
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
    final rules = ref.watch(genreRulesProvider).value ?? const <String, GenreRule>{};
    final all = daylistGenreTree(l, rules, ref.watch(genreListProvider).value ?? const <GenreCount>[]);
    final q = searchFold(_q.trim());
    bool hit(String name) => searchFold(name).contains(q);
    // A genre found by name shows all its styles, else only the styles found.
    final shown = [
      for (final g in all)
        if (hit(g.name)) g else if (g.styles.any((s) => hit(s.name)))
          (id: g.id, name: g.name, styles: [for (final s in g.styles) if (hit(s.name)) s]),
    ];
    return Scaffold(
      appBar: CcAppBar(compactTitle: true, title: l.daylistMoodTable),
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
              decoration: searchInputDecoration(context, hint: l.daylistGenreSearch),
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
          for (final g in shown)
            DaylistGenreAccordion(
              g,
              // A search opens what it found.
              key: ValueKey('daylist-group-${g.id}-${q.isNotEmpty}'),
              open: q.isNotEmpty,
              children: [
                _MoodBox(id: g.id, name: g.name, genre: genreNames(g.id, rules[g.id]?.name, table)),
                for (final s in g.styles)
                  _MoodBox(
                    id: s.id,
                    name: s.name,
                    genreName: g.name,
                    genre: genreNames(g.id, rules[g.id]?.name, table),
                    style: genreNames(s.id, rules[s.id]?.name, table),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// The moods of a genre, or of a [style] of it.
class _MoodBox extends ConsumerWidget {
  const _MoodBox({required this.id, required this.name, required this.genre, this.style, this.genreName = ''});

  final String id, name, genreName;
  final GenreNames genre;
  final GenreNames? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.cc.textMuted);
    final table = ref.watch(moodTableProvider);
    final (:moods, :inherited) = moodsShown(table, genre, style);
    final mine = style ?? genre;
    final own = mine.all.where(table.isOwn).toList();
    void set(Set<Mood> v) => ref
        .read(moodTableProvider.notifier)
        .setMoods(mine.known ?? mine.all.first, v, own);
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
              Expanded(child: Text(name, style: text.titleSmall)),
              Text(
                moods.isEmpty
                    ? l.daylistNoMood
                    : l.daylistMoodCount(moods.length),
                style: muted,
              ),
            ],
          ),
          if (inherited) Text(l.daylistMoodInherited(genreName), style: muted),
          Wrap(
            spacing: CcDims.gap8,
            runSpacing: CcDims.gap4,
            children: [
              for (final m in Mood.values)
                FilterChip(
                  key: ValueKey('daylist-genre-$id-${m.name}'),
                  label: Text(daylistMoodName(l, m), semanticsLabel: l.daylistGenreMoodLabel(name, daylistMoodName(l, m))),
                  selected: moods.contains(m),
                  onSelected: (v) => set(v ? {...moods, m} : ({...moods}..remove(m))),
                ),
              // Only a style: the way back to inheriting.
              if (style != null && own.isNotEmpty)
                ActionChip(
                  key: ValueKey('daylist-genre-$id-restore'),
                  avatar: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: Text(l.daylistMoodRestore),
                  onPressed: () => ref.read(moodTableProvider.notifier).restore(own),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
