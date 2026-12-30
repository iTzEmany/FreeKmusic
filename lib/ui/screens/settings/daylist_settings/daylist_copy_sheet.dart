import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/daylist/daylist_slots.dart';
import '../../../../data/db/app_database.dart' show GenreRule;
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/daylist_providers.dart';
import '../../../../providers/genre_list_providers.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/cc_sheet.dart';
import '../../daylist/daylist_labels.dart';

/// «Copia da un'altra fascia»: preferred and avoided genres and filters of the picked slot go into slot [index];
/// its hour, share and switch stay.
Future<void> copyDaylistSlot(BuildContext context, WidgetRef ref, int index) async {
  final from = await showCcSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CopySheet(index),
  );
  if (from == null) return;
  final cfg = ref.read(daylistConfigProvider);
  final s = cfg.slots[from];
  await ref
      .read(daylistConfigProvider.notifier)
      .setSlot(index, cfg.slots[index].copyWith(prefer: s.prefer, avoid: s.avoid, filters: s.filters));
}

class _CopySheet extends ConsumerWidget {
  const _CopySheet(this.index);

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.cc.textMuted);
    final cfg = ref.watch(daylistConfigProvider);
    final rules = ref.watch(genreRulesProvider).value ?? const <String, GenreRule>{};
    String summary(DaylistSlot s) => daylistDotted([
      s.prefer.isEmpty
          ? l.daylistAllGenres
          : s.prefer.take(3).map((g) => daylistChoiceLabel(l, g, rules)).join(', '),
      ?daylistFiltersText(l, s.filters),
      if (!s.enabled) l.daylistCopyOff,
    ]);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Semantics(header: true, child: Text(l.daylistCopy, style: text.titleMedium)),
              subtitle: Text(l.daylistCopyNote(daylistSlotName(l, index))),
            ),
            for (var i = 0; i < DaylistConfig.slotCount; i++)
              if (i != index)
                ListTile(
                  key: ValueKey('daylist-copy-$i'),
                  title: Text.rich(
                    TextSpan(
                      text: daylistSlotName(l, i),
                      children: [
                        TextSpan(
                          text:
                              ' ${daylistHour(cfg.slots[i].startHour)}–'
                              '${daylistHour(cfg.slots[(i + 1) % DaylistConfig.slotCount].startHour)}',
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                  subtitle: Text(summary(cfg.slots[i])),
                  trailing: const Icon(Icons.content_copy_rounded),
                  onTap: () => Navigator.pop(context, i),
                ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.all(CcDims.margin),
                child: TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
