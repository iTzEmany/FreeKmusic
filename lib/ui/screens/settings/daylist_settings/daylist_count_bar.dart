import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/daylist/daylist_filters.dart';
import '../../../../core/daylist/daylist_slots.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/daylist_count_providers.dart';
import '../../../../providers/daylist_providers.dart';
import '../../../../services/daylist/daylist_models.dart' show kDaylistMinTracks;
import '../../../theme/tokens.dart';
import '../../daylist/suitable_songs_screen.dart';

/// Songs without the value of [filter], whether the slot includes them or not.
int watchDaylistUnknown(WidgetRef ref, DaylistSlot slot, DaylistFilter filter) {
  final f = slot.filters;
  final off = f.includeUnknown.contains(filter)
      ? slot.copyWith(filters: f.copyWith(includeUnknown: {...f.includeUnknown}..remove(filter)))
      : slot;
  return ref.watch(daylistCountProvider(off)).value?.count.missing[filter] ?? 0;
}

/// The number of suitable songs, always at the bottom of the editor; under [kDaylistMinTracks] it says so and
/// offers the one filter to remove.
class DaylistCountBar extends ConsumerStatefulWidget {
  const DaylistCountBar({super.key, required this.index});

  final int index;

  @override
  ConsumerState<DaylistCountBar> createState() => _DaylistCountBarState();
}

class _DaylistCountBarState extends ConsumerState<DaylistCountBar> {
  /// The last count: it stays on screen while the next one is made.
  DaylistCount? _last;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final slot = ref.watch(daylistConfigProvider).slots[widget.index];
    final async = ref.watch(daylistCountProvider(slot));
    final count = _last = async.value?.count ?? _last;
    final few = count != null && count.suitable < kDaylistMinTracks;
    return Material(
      color: cc.surface1,
      shape: Border(top: BorderSide(color: cc.surface3)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap6, CcDims.margin, CcDims.gap10).withDock(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (few) _warning(slot, count),
            _number(slot, count, few, failed: count == null && async.hasError),
            if (few) ?_remedy(slot, count),
          ],
        ),
      ),
    );
  }

  /// The active filter whose removal recovers most, if that is enough.
  DaylistFilter? _best(DaylistSlot slot, DaylistCount count) {
    DaylistFilter? best;
    for (final f in slot.filters.active) {
      if (best == null || count.without[f]! > count.without[best]!) best = f;
    }
    return best != null && count.without[best]! >= kDaylistMinTracks ? best : null;
  }

  Widget _warning(DaylistSlot slot, DaylistCount count) {
    final l = context.l10n;
    final cc = context.cc;
    final alone = slot.filters.active.isNotEmpty && _best(slot, count) == null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CcDims.gap6),
      child: Row(
        spacing: CcDims.gap8,
        children: [
          Icon(Icons.warning_amber_rounded, color: cc.error),
          Expanded(
            child: Text(
              [l.daylistTooFewNow(kDaylistMinTracks), if (alone) l.daylistOneNotEnough].join(' '),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(color: cc.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _number(DaylistSlot slot, DaylistCount? count, bool few, {required bool failed}) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final color = few ? cc.error : cc.text;
    final missing = [
      for (final f in slot.filters.active)
        if (slot.filters.includeUnknown.contains(f)) ...[
          if ((count?.included[f] ?? 0) > 0) l.daylistIncluded(count!.included[f]!, l.daylistDatum(f.name)),
        ] else if ((count?.missing[f] ?? 0) > 0)
          l.daylistMissing(count!.missing[f]!, l.daylistDatum(f.name)),
    ];
    final note = failed ? l.loadFailed : (missing.isEmpty ? l.daylistNoneMissing : missing.join(', '));
    final word = l.daylistSuitable(count?.suitable ?? 0);
    void open() => openSuitableSongs(context, widget.index);
    return Semantics(
      key: const ValueKey('daylist-count'),
      container: true,
      button: true,
      liveRegion: true,
      excludeSemantics: true,
      label: count == null ? (failed ? '$word, $note' : word) : '${count.suitable} $word, $note',
      hint: l.daylistSuitableOpen,
      onTap: open,
      child: InkWell(
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: CcDims.gap48),
          child: Row(
            spacing: CcDims.gap8,
            children: [
              if (count != null) Text('${count.suitable}', style: text.displaySmall?.copyWith(color: color)),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(word, style: text.titleSmall?.copyWith(color: color)),
                    if (count != null || failed) Text(note, style: text.bodySmall?.copyWith(color: cc.textMuted)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: cc.text),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _remedy(DaylistSlot slot, DaylistCount count) {
    final l = context.l10n;
    final cc = context.cc;
    final f = _best(slot, count);
    if (f == null) return null;
    return Padding(
      padding: const EdgeInsets.only(top: CcDims.gap6),
      child: OutlinedButton(
        key: const ValueKey('daylist-remedy'),
        style: OutlinedButton.styleFrom(
          foregroundColor: cc.text,
          side: BorderSide(color: cc.error),
          minimumSize: const Size.fromHeight(CcDims.gap48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(CcDims.rGrid)),
        ),
        onPressed: () => ref
            .read(daylistConfigProvider.notifier)
            .setSlot(widget.index, slot.copyWith(filters: slot.filters.without(f))),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: CcDims.gap24,
            children: [Text(l.daylistWithout(l.daylistFilterName(f.name), count.without[f]!)), Text(l.daylistDrop)],
          ),
        ),
      ),
    );
  }
}
