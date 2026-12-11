import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../../core/theme/cc_colors.dart';

/// Square sample of a theme: its background, an accent dot and its name.
class ThemeSwatch extends StatelessWidget {
  const ThemeSwatch({
    super.key,
    required this.label,
    required this.colors,
    required this.selected,
    required this.onTap,
    this.mark,
    this.glow = false,
    this.other,
  });

  final String label;
  final CcColors colors;
  final bool selected;
  final VoidCallback onTap;

  /// An icon in place of the accent dot («new theme»).
  final IconData? mark;

  /// A violet tint toward the theme's hero colour (told apart from a plain black one).
  final bool glow;

  /// A second palette shown on the right half («Sistema»: light or dark).
  final CcColors? other;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(CcDims.rCard),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: colors.bg,
                  gradient: glow
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color.lerp(colors.bg, colors.heroBase, 0.7)!, colors.bg],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(CcDims.rCard),
                  border: Border.all(
                    color: selected ? cc.accent : cc.surface3,
                    width: selected ? 2 : 1,
                  ),
                ),
                alignment: Alignment.center,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (other != null)
                      Positioned.fill(
                        child: Row(
                          children: [
                            const Expanded(child: SizedBox()),
                            Expanded(child: ColoredBox(color: other!.bg)),
                          ],
                        ),
                      ),
                    // Surface strip: the layers of the theme, not only its ground.
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 14,
                      child: ColoredBox(color: colors.surface2),
                    ),
                    if (mark != null)
                      Icon(mark, color: colors.accent)
                    else
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: CcDims.gap6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: selected ? cc.text : cc.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
