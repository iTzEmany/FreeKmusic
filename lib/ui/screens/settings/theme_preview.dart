import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/background_contrast.dart';
import '../../../core/theme/cc_colors.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/player_streams.dart' show currentTrackProvider, liveCurrentTrackProvider;
import '../../../services/theme/background_image.dart';
import '../../theme/app_theme.dart';
import '../../theme/cover_tint.dart';
import '../../theme/tokens.dart';

/// A few real widgets in the theme being made, so the colours can be judged
/// together before they are saved.
class ThemePreview extends StatelessWidget {
  const ThemePreview({
    super.key,
    required this.colors,
    required this.background,
  });

  final CcColors colors;
  final ThemeBackground background;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final data = buildThemeFromColors(colors, false);
    return Theme(
      data: data,
      child: Builder(
        builder: (context) {
          final text = Theme.of(context).textTheme;
          return ClipRRect(
            borderRadius: BorderRadius.circular(CcDims.rCard),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.bg,
                border: Border.all(color: colors.surface3),
                borderRadius: BorderRadius.circular(CcDims.rCard),
              ),
              // The same background as the app (picture, blur, dim, gradient).
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AppBackground(
                      colors: colors,
                      background: background,
                      child: const SizedBox.shrink(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(CcDims.gap12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.tokenText, style: text.titleMedium),
                        const SizedBox(height: CcDims.gap8),
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colors.surface3,
                                borderRadius: BorderRadius.circular(
                                  CcDims.rList,
                                ),
                              ),
                              child: Icon(
                                Icons.music_note_rounded,
                                color: colors.accent,
                              ),
                            ),
                            const SizedBox(width: CcDims.gap12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l.tokenText, style: text.bodyLarge),
                                  Text(
                                    l.tokenTextMuted,
                                    style: text.bodyMedium,
                                  ),
                                  Text(
                                    l.tokenTextFaint,
                                    style: text.bodySmall?.copyWith(
                                      color: colors.textFaint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: CcDims.gap12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: CcDims.gap12,
                            vertical: CcDims.gap8,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface1,
                            borderRadius: BorderRadius.circular(CcDims.rCard),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l.tokenSurface1,
                                  style: text.bodyMedium,
                                ),
                              ),
                              Switch(value: true, onChanged: (_) {}),
                            ],
                          ),
                        ),
                        const SizedBox(height: CcDims.gap8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: CcDims.gap12,
                            vertical: CcDims.gap8,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface2,
                            borderRadius: BorderRadius.circular(CcDims.rCard),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l.tokenSurface2,
                                  style: text.bodyMedium,
                                ),
                              ),
                              Text(
                                l.tokenError,
                                style: TextStyle(color: colors.error),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: CcDims.gap12),
                        Wrap(
                          spacing: CcDims.gap8,
                          runSpacing: CcDims.gap8,
                          children: [
                            FilledButton(
                              onPressed: () {},
                              child: Text(l.tokenOnAccent),
                            ),
                            OutlinedButton(
                              onPressed: () {},
                              child: Text(l.tokenAccent),
                            ),
                            Chip(
                              label: Text(l.tokenAccentSoft),
                              backgroundColor: colors.surface3,
                              labelStyle: TextStyle(color: colors.accentSoft),
                              side: BorderSide.none,
                            ),
                          ],
                        ),
                        _Badge(colors: colors, background: background),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The sign on the preview: text hard to read on this background, or colours
/// moved to keep it readable.
class _Badge extends StatefulWidget {
  const _Badge({required this.colors, required this.background});

  final CcColors colors;
  final ThemeBackground background;

  @override
  State<_Badge> createState() => _BadgeState();
}

class _BadgeState extends State<_Badge> {
  /// A small copy of the picture, to find the point the text reads worst on.
  Uint8List? _pixels;
  String? _key;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  @override
  void didUpdateWidget(_Badge old) {
    super.didUpdateWidget(old);
    _measure();
  }

  /// New pictures (`clamped`) are held within the limit: nothing to measure.
  Future<void> _measure() async {
    final b = widget.background;
    final path = b.kind == ThemeBackgroundKind.image && !b.clamped ? b.imagePath : null;
    final blur = b.blur.round();
    final key = path == null ? null : '$blur $path';
    if (key == _key) return;
    _key = key;
    _pixels = null;
    if (path == null) return;
    final shown = blur > 0 ? await blurredBackground(path, blur.toDouble()) : path;
    // shortcut: a 96 px copy averages away smaller bright specks; measure a larger one if one ever hides text.
    final pixels = shown == null ? null : await readRgba(File(shown), 96);
    if (mounted && key == _key) setState(() => _pixels = pixels);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.background.kind != ThemeBackgroundKind.cover) return _sign(context, const []);
    return Consumer(
      builder: (context, ref, _) {
        final key = (ref.watch(liveCurrentTrackProvider).value ?? ref.watch(currentTrackProvider).value)?.coverKey;
        final cover = key == null ? null : ref.watch(coverPaletteProvider(key)).value;
        return _sign(context, cover ?? const []);
      },
    );
  }

  /// The secondary text on the point of the painted background it reads worst on.
  String _ratioLine(BuildContext context, List<Color> cover, bool adapted) {
    final l = context.l10n;
    final c = widget.colors, b = widget.background;
    final colors = b.kind == ThemeBackgroundKind.cover && b.variant == 1
        ? [worstColored(c.textMuted, c.text, c.bg)]
        : [...safeBackgroundColors(b, c, cover: cover), c.bg];
    var ratio = colors.map((x) => contrastRatio(c.textMuted, x)).reduce(math.min);
    // Under dark text a blend can be darker than every colour in it.
    if (c.isLight) ratio = math.min(ratio, (darkestBlend(colors) + 0.05) / (c.textMuted.computeLuminance() + 0.05));
    // Rounded down: never more than it is.
    final shown = NumberFormat('0.0', l.localeName).format((ratio * 10).floor() / 10);
    if (!adapted) return l.bgRatio(shown);
    return c.isLight ? l.bgRatioLightened(shown) : l.bgRatioDarkened(shown);
  }

  Widget _sign(BuildContext context, List<Color> cover) {
    final l = context.l10n;
    final c = widget.colors, b = widget.background;
    final pixels = _pixels;
    final low = hasLowContrastText(
      c,
      background: b,
      cover: cover,
      imagePoint: pixels == null ? null : worstPixel(pixels, b.dim, c.textMuted, c.bg),
    );
    // At full intensity the painted colours are the limited ones: compare.
    final source = b.kind == ThemeBackgroundKind.cover ? cover : b.colors;
    final blurredCover = b.kind == ThemeBackgroundKind.cover && b.variant == 1;
    final adapted = b.isColored && !blurredCover && !listEquals(safeBackgroundColors(b.copyWith(intensity: 1), c, cover: cover), source);
    if (!low && !b.isColored) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: CcDims.gap12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          // Opaque, so it reads whatever is behind.
          color: Color.alphaBlend(c.surface2, c.bg),
          borderRadius: BorderRadius.circular(CcDims.rList),
        ),
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (low)
                Text(
                  l.themeLowContrastWarning,
                  key: const ValueKey('low-contrast-warning'),
                  style: TextStyle(color: c.text),
                ),
              if (b.isColored && !low)
                Text(
                  _ratioLine(context, cover, adapted),
                  key: ValueKey(adapted ? 'colour-adapted' : 'contrast-ratio'),
                  style: TextStyle(color: c.text),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
