import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/daylist/daylist_filters.dart';
import '../../../../core/daylist/daylist_slots.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/daylist_count_providers.dart';
import '../../../../providers/traits_providers.dart';
import '../../../theme/tokens.dart';
import '../../daylist/daylist_labels.dart';
import 'daylist_count_bar.dart';
import 'daylist_slot_head.dart';
import 'daylist_tempo_filter.dart';

/// The five filters, with «Includi i brani senza …» under the active ones and the state of the measure.
class DaylistFilterSections extends ConsumerWidget {
  const DaylistFilterSections({super.key, required this.slot, required this.onChanged});

  final DaylistSlot slot;
  final ValueChanged<DaylistFilters> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = slot.filters;
    final library = ref.watch(daylistCountLibraryProvider).value;
    // A saved choice the library no longer has stays, to be removed.
    final decades = {...?library?.decades, ...f.decades}.toList()..sort();
    final langs = {...?library?.langs, ...f.langs};
    Set<T> toggled<T>(Set<T> of, T v) => of.contains(v) ? ({...of}..remove(v)) : {...of, v};
    Widget include(DaylistFilter filter) => _Include(slot: slot, filter: filter, onChanged: onChanged);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (f.isActive(DaylistFilter.tempo) || f.isActive(DaylistFilter.intensity)) const _Measured(),
        DaylistGroupTitle(l.daylistTempo, hint: l.daylistTempoHint),
        DaylistTempoFilter(
          min: f.bpmMin,
          max: f.bpmMax,
          onChanged: (min, max) => onChanged(f.copyWith(bpmMin: () => min, bpmMax: () => max)),
        ),
        include(DaylistFilter.tempo),
        DaylistGroupTitle(l.traitIntensity, hint: l.daylistIntensityHint),
        _Chips([
          for (var i = 0; i < 3; i++)
            daylistChip(
              'daylist-level-$i',
              daylistLevelName(l, i),
              f.levels.contains(i),
              () => onChanged(f.copyWith(levels: toggled(f.levels, i))),
            ),
        ]),
        include(DaylistFilter.intensity),
        if (decades.isNotEmpty) ...[
          DaylistGroupTitle(l.daylistEra),
          _Chips([
            for (final d in decades)
              daylistChip(
                'daylist-decade-$d',
                daylistDecade(d),
                f.decades.contains(d),
                () => onChanged(f.copyWith(decades: toggled(f.decades, d))),
              ),
          ]),
          include(DaylistFilter.era),
        ],
        DaylistGroupTitle(l.traitVoice),
        _Chips([
          for (final (sung, label) in [(true, l.traitSung), (false, l.traitInstrumental)])
            daylistChip(
              'daylist-voice-$sung',
              label,
              f.sung == sung,
              () => onChanged(f.copyWith(sung: () => f.sung == sung ? null : sung)),
            ),
        ]),
        include(DaylistFilter.voice),
        if (langs.isNotEmpty) ...[
          DaylistGroupTitle(l.daylistLyricsLanguage),
          _Chips([
            for (final c in langs)
              daylistChip(
                'daylist-lang-$c',
                l.traitLanguageName(c),
                f.langs.contains(c),
                () => onChanged(f.copyWith(langs: toggled(f.langs, c))),
              ),
          ]),
          include(DaylistFilter.language),
        ],
      ],
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips(this.chips);

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
    child: Wrap(spacing: CcDims.gap8, runSpacing: CcDims.gap4, children: chips),
  );
}

String _includeText(AppLocalizations l, DaylistFilter f, int n) => switch (f) {
  DaylistFilter.tempo => l.daylistIncludeBpm(n),
  DaylistFilter.intensity => l.daylistIncludeLevel(n),
  DaylistFilter.era => l.daylistIncludeYear(n),
  DaylistFilter.voice => l.daylistIncludeVoice(n),
  DaylistFilter.language => l.daylistIncludeLang(n),
};

/// Only under a filter that keeps songs out for lack of data, or already on.
class _Include extends ConsumerWidget {
  const _Include({required this.slot, required this.filter, required this.onChanged});

  final DaylistSlot slot;
  final DaylistFilter filter;
  final ValueChanged<DaylistFilters> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = slot.filters;
    if (!f.isActive(filter)) return const SizedBox.shrink();
    final on = f.includeUnknown.contains(filter);
    final n = watchDaylistUnknown(ref, slot, filter);
    if (!on && n == 0) return const SizedBox.shrink();
    return SwitchListTile(
      key: ValueKey('daylist-include-${filter.name}'),
      title: Text(_includeText(context.l10n, filter, n)),
      value: on,
      onChanged: (v) => onChanged(
        f.copyWith(includeUnknown: v ? {...f.includeUnknown, filter} : ({...f.includeUnknown}..remove(filter))),
      ),
    );
  }
}

/// «Misurati 800 di 2400» while the measure is not finished (R-415).
class _Measured extends ConsumerWidget {
  const _Measured();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final p = ref.watch(measureProgressProvider).value;
    if (p == null || p.done >= p.total) return const SizedBox.shrink();
    final runner = ref.watch(traitsRunnerProvider);
    final busy = !runner.paused && !runner.waiting && (runner.running || runner.manual);
    return Container(
      margin: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap12, CcDims.margin, 0),
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap4),
      decoration: BoxDecoration(color: context.cc.surface1, borderRadius: BorderRadius.circular(CcDims.rCard)),
      // A Wrap: with large text the button goes under the count.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: CcDims.gap12,
        children: [
          Text(l.daylistMeasured(p.done, p.total)),
          if (!busy)
            TextButton(
              key: const ValueKey('daylist-measure-now'),
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size.square(CcDims.gap48)),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              onPressed: () => ref.read(traitsRunnerProvider.notifier).measureNow(),
              child: Text(l.measureNow),
            ),
        ],
      ),
    );
  }
}
