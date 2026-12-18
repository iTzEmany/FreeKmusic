import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_prefs.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/tokens.dart';

/// The preset chips in one horizontally scrolling row; the selected one is
/// brought into view when the row first appears.
class EqPresetChips extends StatelessWidget {
  const EqPresetChips({super.key, required this.selected, required this.onSelected});

  final EqPreset selected;
  final ValueChanged<EqPreset> onSelected;

  static String name(AppLocalizations l, EqPreset p) => switch (p) {
        EqPreset.flat => l.eqPresetFlat,
        EqPreset.bass => l.eqPresetBass,
        EqPreset.voice => l.eqPresetVoice,
        EqPreset.treble => l.eqPresetTreble,
        EqPreset.rock => l.eqPresetRock,
        EqPreset.pop => l.eqPresetPop,
        EqPreset.jazz => l.eqPresetJazz,
        EqPreset.classical => l.eqPresetClassical,
        EqPreset.electronic => l.eqPresetElectronic,
        EqPreset.hiphop => l.eqPresetHiphop,
        EqPreset.dance => l.eqPresetDance,
        EqPreset.acoustic => l.eqPresetAcoustic,
        EqPreset.podcast => l.eqPresetPodcast,
        EqPreset.bassBoost => l.eqPresetBassBoost,
        EqPreset.custom => l.eqPresetCustom,
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      child: Row(
        children: [
          for (final p in EqPreset.values)
            Padding(
              padding: const EdgeInsets.only(right: CcDims.gap8),
              child: _Chip(
                key: ValueKey(p),
                label: name(l, p),
                selected: p == selected,
                onTap: () => onSelected(p),
              ),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatefulWidget {
  const _Chip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_Chip> createState() => _ChipState();
}

class _ChipState extends State<_Chip> {
  @override
  void initState() {
    super.initState();
    if (widget.selected) _show();
  }

  @override
  void didUpdateWidget(_Chip old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _show();
  }

  void _show() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
      });

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(widget.label),
        selected: widget.selected,
        onSelected: (_) => widget.onTap(),
      );
}
