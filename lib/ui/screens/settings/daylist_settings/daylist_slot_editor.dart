import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/daylist/daylist_slots.dart';
import '../../../../core/platform.dart' show isDesktop;
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/daylist_providers.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/cc_app_bar.dart';
import '../../../widgets/page_frame.dart';
import '../../daylist/daylist_labels.dart';
import 'daylist_copy_sheet.dart';
import 'daylist_count_bar.dart';
import 'daylist_filter_sections.dart';
import 'daylist_genre_chips.dart';
import 'daylist_slot_head.dart';

/// One slot: switch, start hour (1 h steps within [DaylistConfig.canStart]),
/// genres to prefer or avoid, filters, share of suggestions, copy and reset;
/// the number of suitable songs stays at the bottom. Two columns when wide.
class DaylistSlotEditor extends ConsumerStatefulWidget {
  const DaylistSlotEditor(this.index, {super.key});

  final int index;

  @override
  ConsumerState<DaylistSlotEditor> createState() => _DaylistSlotEditorState();
}

class _DaylistSlotEditorState extends ConsumerState<DaylistSlotEditor> {
  /// Which genre picker is open: 'prefer', 'avoid' or null.
  String? _picker;

  int get _i => widget.index;

  void _set(DaylistSlot s) => ref.read(daylistConfigProvider.notifier).setSlot(_i, s);

  Widget _genres(DaylistSlot s, {required bool prefer}) {
    final key = prefer ? 'prefer' : 'avoid';
    return DaylistGenreChips(
      prefer: prefer,
      slot: s,
      pickerOpen: _picker == key,
      onTogglePicker: () => setState(() => _picker = _picker == key ? null : key),
      onPicked: () => setState(() => _picker = null),
      onUpdate: (v) => _set(prefer ? s.copyWith(prefer: v) : s.copyWith(avoid: v)),
    );
  }

  void _reset(DaylistConfig cfg) {
    final d = DaylistConfig.defaults().slots[_i];
    _set(d.copyWith(startHour: cfg.canStart(_i, d.startHour) ? d.startHour : cfg.slots[_i].startHour));
  }

  List<Widget> _who(DaylistConfig cfg) {
    final l = context.l10n;
    final s = cfg.slots[_i];
    return [
      DaylistSlotHead(index: _i),
      DaylistGroupTitle(l.daylistPrefer, hint: l.daylistPreferHint),
      _genres(s, prefer: true),
      DaylistGroupTitle(l.daylistAvoid),
      _genres(s, prefer: false),
    ];
  }

  List<Widget> _tail(DaylistConfig cfg) {
    final l = context.l10n;
    final s = cfg.slots[_i];
    return [
      DaylistGroupTitle(l.daylistShare),
      DaylistShareSection(share: s.sharePercent, onChanged: (v) => _set(s.copyWith(sharePercent: v))),
      Padding(
        padding: const EdgeInsets.fromLTRB(CcDims.gap8, CcDims.gap8, 0, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton.icon(
              key: const ValueKey('daylist-copy'),
              icon: const Icon(Icons.content_copy_rounded),
              label: Text(l.daylistCopy),
              onPressed: () => copyDaylistSlot(context, ref, _i),
            ),
            TextButton(
              key: const ValueKey('daylist-reset-slot'),
              onPressed: () => _reset(cfg),
              child: Text(l.daylistResetSlot),
            ),
          ],
        ),
      ),
    ];
  }

  /// Desktop: from the left, under the title, as the other settings pages; else centred.
  Widget _framed({required Widget child, double? heightFactor}) => isDesktop
      ? Align(
          alignment: Alignment.topLeft,
          heightFactor: heightFactor,
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: CcDims.listWidth), child: child),
        )
      : PageFrame.list(heightFactor: heightFactor, child: child);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cfg = ref.watch(daylistConfigProvider);
    final s = cfg.slots[_i];
    final end = cfg.slots[(_i + 1) % DaylistConfig.slotCount].startHour;
    final filters = DaylistFilterSections(slot: s, onChanged: (f) => _set(s.copyWith(filters: f)));
    return Scaffold(
      appBar: CcAppBar(
        compactTitle: true,
        titleWidget: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(daylistSlotName(l, _i), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              '${'${s.startHour}'.padLeft(2, '0')}–${'$end'.padLeft(2, '0')}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted),
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= CcDims.statsTwoColumns * MediaQuery.textScalerOf(context).scale(1);
          return Column(
            children: [
              Expanded(
                child: _framed(
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: CcDims.gap24),
                    children: wide
                        ? [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: CcDims.gap16,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [..._who(cfg), ..._tail(cfg)],
                                  ),
                                ),
                                Expanded(child: filters),
                              ],
                            ),
                          ]
                        : [..._who(cfg), filters, ..._tail(cfg)],
                  ),
                ),
              ),
              // Never more than half the page: with large text the bar scrolls inside itself.
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight / 2),
                child: _framed(heightFactor: 1, child: DaylistCountBar(index: _i)),
              ),
            ],
          );
        },
      ),
    );
  }
}
