import 'package:material_ui/material_ui.dart';

import '../../../core/theme/cc_colors.dart';
import '../../../core/theme/custom_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../theme/background_presets.dart';
import '../../theme/theme_background.dart';
import '../../theme/tokens.dart';
import '../../widgets/focus_ring_button.dart';

String backgroundKindLabel(AppLocalizations l, ThemeBackgroundKind k) => switch (k) {
  ThemeBackgroundKind.solid => l.bgSolid,
  ThemeBackgroundKind.gradient => l.bgGradient,
  ThemeBackgroundKind.image => l.bgImage,
  ThemeBackgroundKind.mesh => l.bgMesh,
  ThemeBackgroundKind.blobs => l.bgBlobs,
  ThemeBackgroundKind.waves => l.bgWaves,
  ThemeBackgroundKind.cover => l.bgCover,
};

/// The seven kinds as small previews of [background], three in a row (two
/// with large text). The previews never move and ignore intensity, dim and
/// blur, so dragging a slider does not paint them again.
class BackgroundKindGrid extends StatelessWidget {
  const BackgroundKindGrid({
    super.key,
    required this.colors,
    required this.background,
    required this.picked,
    required this.onPick,
  });

  final CcColors colors;
  final ThemeBackground background;

  /// The colours the previews show (held while one is being dragged).
  final List<Color> picked;
  final ValueChanged<ThemeBackgroundKind> onPick;

  ThemeBackground _preview(ThemeBackgroundKind k) => ThemeBackground(
    kind: k,
    gradientEnd: background.gradientEnd ?? colors.heroBase,
    angle: background.angle,
    imagePath: background.imagePath,
    colors: picked.length >= 2 ? picked : defaultBackgroundColors(k),
    variant: background.variant,
  );

  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 2 : 3;
    return LayoutBuilder(
      builder: (context, c) {
        final width = (c.maxWidth - CcDims.gap8 * (columns - 1)) / columns;
        return Wrap(
          spacing: CcDims.gap8,
          runSpacing: CcDims.gap8,
          children: [
            for (final k in ThemeBackgroundKind.values)
              SizedBox(
                width: width,
                child: _KindTile(
                  key: ValueKey('bg-kind-${k.name}'),
                  label: backgroundKindLabel(context.l10n, k),
                  // A kind from a later version is painted plain but none is picked.
                  selected: background.rawKind == null && background.kind == k,
                  colors: colors,
                  preview: _preview(k),
                  onTap: () => onPick(k),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _KindTile extends StatelessWidget {
  const _KindTile({
    super.key,
    required this.label,
    required this.selected,
    required this.colors,
    required this.preview,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final CcColors colors;
  final ThemeBackground preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    const radius = BorderRadius.all(Radius.circular(CcDims.rCard));
    // Without a picture or a track these two would look like «plain colour».
    final icon = switch (preview.kind) {
      ThemeBackgroundKind.image when preview.imagePath == null => Icons.image_outlined,
      ThemeBackgroundKind.cover => Icons.music_note_rounded,
      _ => null,
    };
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: FocusRing(
        radius: radius,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(CcDims.gap4),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(width: 2, color: selected ? cc.accent : Colors.transparent),
              ),
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 96 / 60,
                    // Outlined: a plain thumbnail has the colour of the page.
                    child: Container(
                      foregroundDecoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(Radius.circular(CcDims.rList)),
                        border: Border.all(color: cc.surface3),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.all(Radius.circular(CcDims.rList)),
                        child: _Thumbnail(colors: colors, preview: preview, icon: icon),
                      ),
                    ),
                  ),
                  const SizedBox(height: CcDims.gap4),
                  Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelMedium),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.colors, required this.preview, this.icon});

  final CcColors colors;
  final ThemeBackground preview;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ColoredBox(color: colors.bg),
      // Drawn as a page and scaled down, so the shapes keep their proportions.
      FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: 240,
          height: 150,
          child: AppBackground(colors: colors, background: preview, child: const SizedBox.shrink()),
        ),
      ),
      if (icon != null) Icon(icon, color: colors.textMuted),
    ],
  );
}
