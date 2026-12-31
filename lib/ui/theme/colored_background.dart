import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable, listEquals, visibleForTesting;
import 'package:material_ui/material_ui.dart';

import '../../core/app_log.dart';
import '../../core/theme/background_contrast.dart';
import '../../core/theme/cc_colors.dart';
import '../../core/theme/theme_background_model.dart';
import 'background_painters.dart';
import 'tokens.dart';

/// The drift moves about one dp a second: 12 steps a second look the same as 60 and cost a fifth of the processor
/// (43 % of a core on the Redmi at 60).
const _step = Duration(milliseconds: 83);

/// Steps of one way (18 s) of the drift, and of the fade to the second picture.
const _steps = 216;

/// How many backgrounds are drifting now.
@visibleForTesting
int driftingBackgrounds = 0;

final _covers = ValueNotifier(0);

/// How many opaque pages hide the app's background just now.
ValueListenable<int> get backgroundCovers => _covers;

/// Says that [child] paints the whole screen while [active]: the background
/// behind the app stops moving.
class CoversBackground extends StatefulWidget {
  const CoversBackground({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<CoversBackground> createState() => _CoversBackgroundState();
}

class _CoversBackgroundState extends State<CoversBackground> {
  bool _counted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _count();
  }

  @override
  void didUpdateWidget(CoversBackground old) {
    super.didUpdateWidget(old);
    _count();
  }

  void _count({bool gone = false}) {
    // Tickers are off offstage (a hidden tab, or under a later page, see-through
    // or not): such a page hides nothing.
    final now = !gone && widget.active && TickerMode.valuesOf(context).enabled;
    if (now == _counted) return;
    _counted = now;
    final d = now ? 1 : -1;
    // Listeners may not be told while the tree is being built or torn down.
    WidgetsBinding.instance.addPostFrameCallback((_) => _covers.value += d);
  }

  @override
  void dispose() {
    _count(gone: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// What the [ColoredBackground] at [key] shows, once more, as one still picture in the same phase; the drift
/// waits while it is mounted, so nothing jumps at the hand-over. Null when none is mounted there.
Widget? coloredMirrorOf(GlobalKey key) => switch (key.currentState) {
  final _ColoredBackgroundState s => ClipRect(child: _Still(key: ValueKey(s._generation), source: s)),
  _ => null,
};

/// Flattened once: two full-screen pictures blended at every frame of a transition cost too much (271.1b).
class _Still extends StatefulWidget {
  const _Still({super.key, required this.source});

  final _ColoredBackgroundState source;

  @override
  State<_Still> createState() => _StillState();
}

class _StillState extends State<_Still> {
  ui.Image? _flat;
  late final Widget _picture;

  @override
  void initState() {
    super.initState();
    final s = widget.source.._held += 1;
    final at = s._motion?.value;
    if (s._images.length > 1 && at != null) _flat = _blend(s._images, Curves.easeInOut.transform(at));
    _picture = _Pictures(
      images: _flat == null ? s._images : [_flat!],
      margin: s._margin,
      motion: at == null ? null : AlwaysStoppedAnimation(at),
      fill: s.widget.background.kind != ThemeBackgroundKind.image,
    );
  }

  static ui.Image _blend(List<ui.Image> images, double opacity) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawImage(images[0], Offset.zero, Paint())
      ..drawImage(images[1], Offset.zero, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(images[0].width, images[0].height);
    } finally {
      picture.dispose();
    }
  }

  @override
  void dispose() {
    widget.source._held -= 1;
    _flat?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _picture;
}

/// The pictures of a coloured background (or of a picture held within the
/// legibility limit): made once per look, moved and faded by one controller.
class ColoredBackground extends StatefulWidget {
  const ColoredBackground({
    super.key,
    required this.colors,
    required this.background,
    this.cover = const [],
    this.picture,
    this.waiting = false,
    this.drift = true,
  });

  final CcColors colors;
  final ThemeBackground background;

  /// The colours of the cover playing («Colori sfumati»).
  final List<Color> cover;

  /// «Copertina sfocata» or a new picture of the user: the file to prepare.
  final String? picture;

  /// The colours of the next cover are still being read: keep what is shown.
  final bool waiting;

  /// An animated one may move; false stops the drift where it is, nothing else.
  final bool drift;

  @override
  State<ColoredBackground> createState() => _ColoredBackgroundState();
}

class _ColoredBackgroundState extends State<ColoredBackground> with TickerProviderStateMixin {
  late final AppLifecycleListener _life;
  AnimationController? _motion;
  Timer? _drift;
  int _at = 0;
  bool _foreground = true;

  /// Still copies on screen: the drift waits for them.
  int _held = 0;

  /// The limited colours: worked out on a change, not at every build.
  List<Color> _safe = const [];

  /// What [_images] were drawn for, and what is wanted now. Compared by value, never as text: compiled apps
  /// drop `toString` of `Color` and `Size`, so every colour would read the same.
  Object? _shown, _wanted;
  List<ui.Image> _images = const [];
  int _generation = 0;
  double _margin = 1;
  (PictureJob, Color)? _job;
  bool _drawing = false;

  bool get _isPicture =>
      widget.background.kind == ThemeBackgroundKind.image ||
      (widget.background.kind == ThemeBackgroundKind.cover && widget.background.variant == 1);

  static bool _visible(AppLifecycleState? s) =>
      s != AppLifecycleState.hidden && s != AppLifecycleState.paused && s != AppLifecycleState.detached;

  @override
  void initState() {
    super.initState();
    _foreground = _visible(WidgetsBinding.instance.lifecycleState);
    _life = AppLifecycleListener(
      onStateChange: (s) {
        _foreground = _visible(s);
        _sync();
      },
    );
    backgroundCovers.addListener(_sync);
    _limit();
  }

  @override
  void didUpdateWidget(ColoredBackground old) {
    super.didUpdateWidget(old);
    if (old.background != widget.background ||
        old.colors != widget.colors ||
        !listEquals(old.cover, widget.cover)) {
      _limit();
    }
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _limit() => _safe = _isPicture
      ? const []
      : safeBackgroundColors(widget.background, widget.colors, cover: widget.cover);

  /// Starts, stops or drops the controller. It exists only with `animated`.
  void _sync() {
    if (!mounted) return;
    if (!widget.background.animated || widget.background.kind == ThemeBackgroundKind.image) {
      _stop();
      _motion?.dispose();
      _motion = null;
      return;
    }
    // Moved by the timer: its own ticker would ask for every frame of the screen.
    final motion = _motion ??= AnimationController(vsync: this, value: _at <= _steps ? _at / _steps : 2 - _at / _steps);
    final reduce = MediaQuery.disableAnimationsOf(context);
    // Inside a page a sheet or dialog covers it; behind the app, an opaque page.
    final route = ModalRoute.of(context);
    final covered = route == null ? backgroundCovers.value > 0 : !(ModalRoute.isCurrentOf(context) ?? true);
    if (widget.drift && !reduce && !covered && _foreground && TickerMode.valuesOf(context).enabled) {
      if (_drift != null) return;
      driftingBackgrounds++;
      _drift = Timer.periodic(_step, (_) {
        if (_held > 0) return;
        _at = (_at + 1) % (2 * _steps);
        motion.value = (_at <= _steps ? _at : 2 * _steps - _at) / _steps;
      });
    } else {
      _stop();
      if (reduce) motion.value = (_at = 0).toDouble();
    }
  }

  void _stop() {
    if (_drift == null) return;
    driftingBackgrounds--;
    _drift!.cancel();
    _drift = null;
  }

  @override
  void dispose() {
    _life.dispose();
    backgroundCovers.removeListener(_sync);
    _stop();
    _motion?.dispose();
    _drop();
    super.dispose();
  }

  void _drop() {
    for (final i in _images) {
      i.dispose();
    }
    _images = const [];
  }

  void _show(List<ui.Image> images, Object key, double margin) {
    _drop();
    _images = images;
    _shown = key;
    _margin = margin;
    _generation++;
  }

  /// Makes the pictures for a page of [size], unless they are those shown.
  void _draw(Size size, double dpr) {
    final b = widget.background;
    if (widget.waiting || size.isEmpty || !size.isFinite) return;
    if (_isPicture) return _drawPicture(size);
    final margin = b.animated ? kBackgroundMargin : 1.0;
    final painted = size * margin;
    final pixels = backgroundPixels(b.kind, b.variant, painted, dpr, margin);
    final Object key = _safe.isEmpty
        ? ''
        : (b.kind, b.variant, b.animated, pixels, size, widget.colors.bg, _safe.map((c) => c.toARGB32()).join(' '));
    // A picture wanted before this one is not wanted any more.
    _wanted = key;
    _job = null;
    if (key == _shown) return;
    final images = <ui.Image>[];
    try {
      for (final t in [if (_safe.isNotEmpty) 0.0, if (_safe.isNotEmpty && b.animated) kBackgroundSecondTime]) {
        images.add(
          renderBackground(
            kind: b.kind,
            variant: b.variant,
            colors: _safe,
            base: widget.colors.bg,
            size: painted,
            pixels: pixels,
            t: t,
          ),
        );
      }
    } on Object catch (e, st) {
      AppLog.e('background not painted: ${b.kind.name}', e, st);
      for (final i in images) {
        i.dispose();
      }
      images.clear();
    }
    _show(images, key, margin);
  }

  void _drawPicture(Size size) {
    final b = widget.background, c = widget.colors;
    final path = widget.picture;
    final isCover = b.kind == ThemeBackgroundKind.cover;
    final margin = isCover ? kCoverMargin : 1.0;
    final (:min, :max) = channelLimits(c);
    final PictureJob? job = path == null
        ? null
        : (
            path: path,
            pixels: isCover
                ? (
                    (size.width * margin * kCoverScale).round().clamp(1, 1000),
                    (size.height * margin * kCoverScale).round().clamp(1, 1000),
                  )
                : null,
            sigma: isCover ? kCoverBlur * kCoverScale : 0,
            vivid: isCover,
            overlay: isCover ? c.bg.withValues(alpha: 1 - b.intensity) : Colors.black.withValues(alpha: b.dim),
            min: min,
            max: max,
            squeeze: isCover,
          );
    final Object key = job == null ? '' : (job, c.bg);
    if (key == _wanted) return;
    _wanted = key;
    _job = job == null ? null : (job, c.bg);
    if (job == null) return _show(const [], key, margin);
    _render();
  }

  /// One picture at a time; a slider being dragged only costs the last value.
  Future<void> _render() async {
    if (_drawing) return;
    _drawing = true;
    while (mounted && _job != null && _shown != _wanted) {
      final (job, base) = _job!;
      final key = _wanted!;
      final image = await renderPicture(job, base);
      if (!mounted || key != _wanted) {
        image?.dispose();
        continue;
      }
      setState(() => _show([?image], key, widget.background.kind == ThemeBackgroundKind.cover ? kCoverMargin : 1));
    }
    _drawing = false;
  }

  Widget _picturesNow() => _Pictures(
    key: ValueKey(_generation),
    images: _images,
    margin: _margin,
    motion: _motion,
    fill: widget.background.kind != ThemeBackgroundKind.image,
  );

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cover = widget.background.kind == ThemeBackgroundKind.cover;
    return RepaintBoundary(
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            _draw(constraints.biggest, dpr);
            return AnimatedSwitcher(
              // A new cover fades in; a changed theme just changes.
              duration: cover ? ccDuration(context, CcMotion.page) : Duration.zero,
              layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
              child: _picturesNow(),
            );
          },
        ),
      ),
    );
  }
}

/// Holds its own handles of the pictures, so one fading out outlives them.
class _Pictures extends StatefulWidget {
  const _Pictures({super.key, required this.images, required this.margin, required this.motion, required this.fill});

  final List<ui.Image> images;
  final double margin;
  final Animation<double>? motion;

  /// Drawn for this page (stretched to it), not a picture of the user.
  final bool fill;

  @override
  State<_Pictures> createState() => _PicturesState();
}

class _PicturesState extends State<_Pictures> {
  late final List<ui.Image> _images = [for (final i in widget.images) i.clone()];

  @override
  void dispose() {
    for (final i in _images) {
      i.dispose();
    }
    super.dispose();
  }

  Widget _image(ui.Image image, [Animation<double>? opacity]) => RawImage(
    image: image,
    opacity: opacity,
    fit: widget.fill ? BoxFit.fill : BoxFit.cover,
    filterQuality: FilterQuality.medium,
  );

  @override
  Widget build(BuildContext context) {
    if (_images.isEmpty) return const SizedBox.expand();
    final motion = widget.motion;
    Widget child = Stack(
      fit: StackFit.expand,
      children: [
        _image(_images.first),
        if (_images.length > 1 && motion != null)
          // Opacity on the picture's paint: a FadeTransition costs a layer of the whole screen.
          _image(_images[1], motion.drive(CurveTween(curve: Curves.easeInOut))),
      ],
    );
    if (motion != null) {
      // The mockup's drift: the picture is composed, never drawn again.
      child = AnimatedBuilder(
        animation: motion,
        child: RepaintBoundary(child: child),
        builder: (context, child) {
          final v = Curves.easeInOut.transform(motion.value);
          return FractionalTranslation(
            translation: Offset(ui.lerpDouble(-0.02, 0.025, v)!, ui.lerpDouble(-0.015, 0.02, v)!),
            child: Transform.rotate(
              angle: ui.lerpDouble(-1, 1.5, v)! * 3.14159265 / 180,
              child: Transform.scale(scale: ui.lerpDouble(1.02, 1.08, v)!, child: child),
            ),
          );
        },
      );
    }
    return FractionallySizedBox(widthFactor: widget.margin, heightFactor: widget.margin, child: child);
  }
}
