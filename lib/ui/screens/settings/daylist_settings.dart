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
import 'daylist_settings/daylist_slot_editor.dart';

String _summary(BuildContext context, WidgetRef ref, DaylistSlot s) {
  if (!s.enabled) return context.l10n.daylistSlotOff;
  final rules = ref.watch(genreRulesProvider).value ?? const {};
  return context.l10n.daylistSlotSummary(
    s.prefer.take(3).map((g) => daylistChoiceLabel(context.l10n, g, rules)).join(', '),
    s.sharePercent,
  );
}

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
      },
    );
  }
}
