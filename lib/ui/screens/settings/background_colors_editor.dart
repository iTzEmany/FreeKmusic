import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/background_contrast.dart';
import '../../../core/theme/cc_colors.dart';
import '../../../core/theme/custom_theme.dart';
import '../../../l10n/l10n_ext.dart';
import '../../theme/background_presets.dart';
import '../../theme/tokens.dart';
import '../../widgets/color_picker.dart';
import 'theme_labels.dart';

/// The colours of mesh, blobs and waves: up to four swatches (a tap opens the
/// picker below) and six suggestions.
class BackgroundColorsEditor extends StatelessWidget {
  const BackgroundColorsEditor({
    super.key,
    required this.colors,
    required this.open,
    required this.recent,
    required this.onOpen,
    required this.onChanged,
  });

  final List<Color> colors;

  /// The swatch whose picker is shown.
  final int? open;
  final List<Color> recent;
  final ValueChanged<int?> onOpen;
  final ValueChanged<List<Color>> onChanged;

  void _add() {
    final next = [...kPresetSunset, ...kPresetLagoon].firstWhere((c) => !colors.contains(c));
    onChanged([...colors, next]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final i = open != null && open! < colors.length ? open : null;
    final presets = [
      (l.bgPresetSunset, kPresetSunset),
      (l.bgPresetLagoon, kPresetLagoon),
      (l.bgPresetForest, kPresetForest),
      (l.bgPresetRaspberry, kPresetRaspberry),
      (l.bgPresetPaper, kPresetPaper),
      (l.bgPresetEmber, kPresetEmber),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.bgColors(colors.length), style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: CcDims.gap8),
        Wrap(
          spacing: CcDims.gap8,
          runSpacing: CcDims.gap8,
          children: [
            for (final (n, c) in colors.indexed)
              _Swatch(
                key: ValueKey('bg-color-$n'),
                color: c,
                label: '${l.bgColorN(n + 1)} ${colorToHex(c)}',
                open: i == n,
                onTap: () => onOpen(i == n ? null : n),
              ),
            if (colors.length < 4)
              IconButton.outlined(
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                tooltip: l.bgAddColor,
                icon: const Icon(Icons.add_rounded),
                onPressed: _add,
              ),
            if (colors.length > 3)
              IconButton.outlined(
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                tooltip: l.bgRemoveColor,
                icon: const Icon(Icons.remove_rounded),
                onPressed: () {
                  onOpen(null);
                  onChanged(colors.sublist(0, colors.length - 1));
                },
              ),
          ],
        ),
        if (i != null)
          Padding(
            padding: const EdgeInsets.only(top: CcDims.gap8),
            child: CcColorPicker(
              key: ValueKey('bg-picker-$i'),
              color: colors[i],
              recent: recent,
              labels: pickerLabels(l),
              onChanged: (c) => onChanged([...colors]..[i] = c.withAlpha(0xFF)),
            ),
          ),
        const SizedBox(height: CcDims.gap8),
        Wrap(
          spacing: CcDims.gap8,
          runSpacing: CcDims.gap8,
          children: [
            for (final (name, preset) in presets)
              ChoiceChip(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(CcDims.rCard)),
                padding: const EdgeInsets.all(CcDims.gap8), // room for the 16 dp dots
                showCheckmark: false,
                avatar: _Dots(preset),
                avatarBoxConstraints: const BoxConstraints.tightFor(width: 32, height: 16),
                label: Text(name),
                selected: listEquals(colors, preset),
                onSelected: (_) {
                  onOpen(null);
                  onChanged(preset);
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// The picked colours the legibility limit moves, each next to what is painted.
class BackgroundAdapted extends StatelessWidget {
  const BackgroundAdapted({super.key, required this.colors, required this.background});

  /// The resolved theme.
  final CcColors colors;
  final ThemeBackground background;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final style = Theme.of(context).textTheme.bodySmall;
    final picked = background.colors;
    // At full intensity only the limit moves a colour; shown is what is painted.
    final limited = safeBackgroundColors(background.copyWith(intensity: 1), colors);
    final shown = safeBackgroundColors(background, colors);
    final moved = [
      for (var i = 0; i < limited.length; i++)
        if (limited[i] != picked[i]) i,
    ];
    Widget dot(Color c) => Container(
      width: CcDims.gap16,
      height: CcDims.gap16,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: context.cc.textFaint)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: CcDims.gap8),
      child: moved.isEmpty
          ? Text(l.bgNoneAdapted, style: style)
          : Wrap(
              spacing: CcDims.gap12,
              runSpacing: CcDims.gap8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l.bgAdapted, style: style),
                for (final i in moved)
                  Semantics(
                    key: ValueKey('adapted-$i'),
                    label: '${colorToHex(picked[i])} ${colorToHex(shown[i])}',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        dot(picked[i]),
                        Icon(Icons.arrow_forward_rounded, size: CcDims.gap16, color: context.cc.textMuted),
                        dot(shown[i]),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots(this.colors);

  final List<Color> colors;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.all(Radius.circular(CcDims.gap8)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final c in colors) Expanded(child: ColoredBox(color: c))],
    ),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch({super.key, required this.color, required this.label, required this.open, required this.onTap});

  final Color color;
  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    const radius = BorderRadius.all(Radius.circular(CcDims.rList));
    return Semantics(
      button: true,
      selected: open,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(width: open ? 3 : 1, color: open ? cc.text : cc.textFaint),
        ),
        child: InkWell(borderRadius: radius, onTap: onTap, child: const SizedBox.square(dimension: 48)),
      ),
    );
  }
}
