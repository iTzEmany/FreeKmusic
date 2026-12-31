import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/theme/background_image.dart';
import '../../core/theme/custom_theme.dart';
import '../../core/theme/cc_colors.dart';
import '../../providers/player_streams.dart' show currentTrackProvider, liveCurrentTrackProvider;
import '../widgets/cover_image.dart';
import 'colored_background.dart';
import 'cover_tint.dart';
import 'tokens.dart';

/// The gradient of [b] from the theme's background to its end colour, or null
/// when [b] is not a gradient.
LinearGradient? themeGradient(CcColors c, ThemeBackground b) {
  final end = b.gradientEnd;
  if (b.kind != ThemeBackgroundKind.gradient || end == null) return null;
  final a = b.angle * math.pi / 180;
  // 0 is towards the top, 90 towards the right, 180 towards the bottom.
  final dx = math.sin(a), dy = -math.cos(a);
  return LinearGradient(
    begin: Alignment(-dx, -dy),
    end: Alignment(dx, dy),
    colors: [c.bg, end],
  );
}

/// Makes (once) the blurred copy of a background picture; swapped in tests.
typedef BackgroundBlurrer = Future<String?> Function(String path, double blur);

/// Behind every page: the gradient or the picture of the theme in use. Pages
/// are see-through while one is active (see `buildThemeFromColors`). A blurred
/// picture is drawn from its blurred copy: nothing is filtered on screen.
class AppBackground extends StatefulWidget {
  const AppBackground({
    super.key,
    required this.colors,
    required this.background,
    required this.child,
    this.blurrer = blurredBackground,
    this.drift = true,
  });

  final CcColors colors;
  final ThemeBackground background;
  final Widget child;
  final BackgroundBlurrer blurrer;

  /// An animated background may move; false holds it where it is.
  final bool drift;

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground> {
  /// The blurred copy on screen; the last one stays while the next is made
  /// (dragging the slider), the plain colour before the first.
  String? _blurred;
  int _request = 0;

  /// The coloured layer, for [ThemeBackdrop] to show the same one.
  final _painted = GlobalKey();

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(AppBackground old) {
    super.didUpdateWidget(old);
    final b = widget.background, o = old.background;
    if (b.imagePath != o.imagePath || b.blur.round() != o.blur.round()) _resolve();
  }

  void _resolve() {
    final path = widget.background.imagePath;
    final blur = widget.background.blur.round();
    final id = ++_request;
    if (path == null || blur <= 0) {
      _blurred = null;
      return;
    }
    widget.blurrer(path, blur.toDouble()).then((out) {
      if (mounted && id == _request) setState(() => _blurred = out);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.background.isCustom) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: ColoredBox(color: widget.colors.bg)),
        Positioned.fill(child: _layer(context)),
        widget.child,
      ],
    );
  }

  Widget _layer(BuildContext context) {
    final background = widget.background;
    return switch (background.kind) {
      ThemeBackgroundKind.solid => const SizedBox.shrink(),
      ThemeBackgroundKind.gradient => DecoratedBox(
        decoration: BoxDecoration(gradient: themeGradient(widget.colors, background)),
      ),
      ThemeBackgroundKind.image => _picture(background),
      ThemeBackgroundKind.mesh || ThemeBackgroundKind.blobs || ThemeBackgroundKind.waves => ColoredBackground(
        key: _painted,
        colors: widget.colors,
        background: background,
        drift: widget.drift,
      ),
      ThemeBackgroundKind.cover => _CoverLayer(painted: _painted, colors: widget.colors, background: background, drift: widget.drift),
    };
  }

  Widget _picture(ThemeBackground background) {
    final path = background.blur.round() > 0 ? _blurred : background.imagePath;
    // A new picture is shown from a copy held within the legibility limit.
    if (background.clamped) {
      return ColoredBackground(key: _painted, colors: widget.colors, background: background, picture: path, drift: widget.drift);
    }
    if (path == null) return const SizedBox.shrink();
    return Stack(
      fit: StackFit.expand,
      children: [
        // A file that is gone or damaged leaves the plain colour behind.
        Image.file(
          File(path),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
        if (background.dim > 0)
          ColoredBox(color: Colors.black.withValues(alpha: background.dim)),
      ],
    );
  }
}

/// The app's own background once more, opaque and in the same phase of its
/// animation, for a see-through page that must hide what is below while it
/// opens or closes. Plain `bg` without an [AppBackground] above.
class ThemeBackdrop extends StatelessWidget {
  const ThemeBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.findAncestorStateOfType<_AppBackgroundState>();
    if (app == null) return ColoredBox(color: context.cc.bg);
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: app.widget.colors.bg),
          coloredMirrorOf(app._painted) ?? app._layer(context),
        ],
      ),
    );
  }
}

/// The background made from the cover of the track playing; plain without one.
class _CoverLayer extends ConsumerWidget {
  const _CoverLayer({required this.painted, required this.colors, required this.background, required this.drift});

  final GlobalKey painted;
  final CcColors colors;
  final ThemeBackground background;
  final bool drift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (ref.watch(liveCurrentTrackProvider).value ?? ref.watch(currentTrackProvider).value)?.coverKey;
    if (background.variant == 1) {
      final file = key == null ? null : ref.watch(coverThumbProvider(key));
      return ColoredBackground(key: painted, colors: colors, background: background, picture: file?.path, drift: drift);
    }
    final palette = key == null ? const <Color>[] : ref.watch(coverPaletteProvider(key)).value;
    return ColoredBackground(
      key: painted,
      colors: colors,
      background: background,
      cover: palette ?? const [],
      waiting: palette == null,
      drift: drift,
    );
  }
}
