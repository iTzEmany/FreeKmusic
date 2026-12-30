import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/daylist/daylist_slots.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/daylist_providers.dart';
import '../../../theme/tokens.dart';
import '../../daylist/daylist_labels.dart';

/// Title of a group of the slot editor, with a short explanation beside it.
class DaylistGroupTitle extends StatelessWidget {
  const DaylistGroupTitle(this.title, {super.key, this.hint});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap20, CcDims.margin, CcDims.gap8),
      child: Semantics(
        header: true,
        child: Text.rich(
          TextSpan(
            text: title,
            children: [
              if (hint != null)
                TextSpan(text: ' $hint', style: text.bodyMedium?.copyWith(color: context.cc.textMuted)),
            ],
          ),
          style: text.titleMedium,
        ),
      ),
    );
  }
}

/// A choice that says whether it is chosen, 48 dp high on every platform.
Widget daylistChip(String key, String label, bool selected, VoidCallback onTap, {bool fill = false}) => FilterChip(
  key: ValueKey(key),
  label: fill ? SizedBox(width: double.infinity, child: Text(label, textAlign: TextAlign.center)) : Text(label),
  selected: selected,
  materialTapTargetSize: MaterialTapTargetSize.padded,
  visualDensity: VisualDensity.standard,
  onSelected: (_) => onTap(),
);

/// On/off and start hour.
class DaylistSlotHead extends ConsumerWidget {
  const DaylistSlotHead({super.key, required this.index});

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cfg = ref.watch(daylistConfigProvider);
    final s = cfg.slots[index];
    final notifier = ref.read(daylistConfigProvider.notifier);
    bool can(int by) => cfg.canStart(index, (s.startHour + by + 24) % 24);
    void move(int by) {
      if (can(by)) notifier.setStart(index, (s.startHour + by + 24) % 24);
    }

    return Column(
      children: [
        SwitchListTile(
          key: const ValueKey('daylist-editor-switch'),
          title: Text(l.daylistSlotSwitch),
          subtitle: Text(s.enabled ? l.daylistRegenAt(daylistHour(s.startHour)) : l.daylistNoCard),
          value: s.enabled,
          onChanged: (v) => notifier.setSlot(index, s.copyWith(enabled: v)),
        ),
        ListTile(
          title: Text(l.daylistStartsAt),
          subtitle: Text(l.daylistEndsAt(daylistHour(cfg.slots[(index + 1) % DaylistConfig.slotCount].startHour))),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: const ValueKey('daylist-earlier'),
                tooltip: l.daylistEarlier,
                icon: const Icon(Icons.remove_rounded),
                onPressed: can(-1) ? () => move(-1) : null,
              ),
              Semantics(
                liveRegion: true,
                child: Text(daylistHour(s.startHour), style: Theme.of(context).textTheme.titleMedium),
              ),
              IconButton(
                key: const ValueKey('daylist-later'),
                tooltip: l.daylistLater,
                icon: const Icon(Icons.add_rounded),
                onPressed: can(1) ? () => move(1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Share of online suggestions; written when the slider is released.
class DaylistShareSection extends StatefulWidget {
  const DaylistShareSection({super.key, required this.share, required this.onChanged});

  final int share;
  final ValueChanged<int> onChanged;

  @override
  State<DaylistShareSection> createState() => _DaylistShareSectionState();
}

class _DaylistShareSectionState extends State<DaylistShareSection> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final share = _drag ?? widget.share.toDouble();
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
            onChanged: (v) => setState(() => _drag = v),
            onChangeEnd: (v) {
              widget.onChanged(v.round());
              setState(() => _drag = null);
            },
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
