import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/player_providers.dart';
import '../../providers/player_streams.dart' show durationProvider, isPlayingProvider;
import '../theme/cover_tint.dart' show ringArcColor;
import '../theme/tokens.dart';
import '../../core/text/format_utils.dart';
import 'seek_bar.dart';
import 'smooth_position.dart';

/// Playback fraction 0..1, or null when the duration is unknown.
double? ringProgress(Duration position, Duration? duration) {
  if (duration == null || duration <= Duration.zero) return null;
  return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
}

/// The cover inside an open ring (the app logo), «Filo e perla»: the played arc
/// fills clockwise from the gap and a pearl, detached from the line on both
/// sides, marks the playhead (hollow when paused). [live] (radio, Jam) paints
/// the arc full, without pearl.
/// With [seekable] (the full player) dragging on the ring seeks, and the ring
/// is a screen-reader slider.
///
/// [position], [duration] and [onSeek] default to the local player; the Jam
/// passes its own (a [SmoothPosition] fed from JamState). A [position] given
/// at first build must stay given.
class RingProgress extends ConsumerStatefulWidget {
  const RingProgress({
    super.key,
    required this.size,
    required this.child,
    this.live = false,
    this.stroke = CcDims.ringStroke,
    this.paused,
    this.seekable = false,
    this.position,
    this.duration,
    this.onSeek,
  });

  final double size;
  final Widget child;
  final bool live;
  final double stroke;
  final bool seekable;

  /// Null: asked to the local player.
  final bool? paused;
  final ValueListenable<Duration>? position;
  final Duration? duration;
  final ValueChanged<Duration>? onSeek;

  /// Side of the circle the cover is clipped to inside a ring of [size].
  static double innerSize(double size, {double stroke = CcDims.ringStroke}) =>
      size -
      2 *
          (stroke <= CcDims.ringStroke
              ? RingPainter.dotRadius(stroke) * 2
              : CcDims.playerRingInset * 2);

  @override
  ConsumerState<RingProgress> createState() => _RingProgressState();
}

class _RingProgressState extends ConsumerState<RingProgress> {
  /// The player's position when none is injected (never for [live]).
  SmoothPosition? _own;
  ValueListenable<Duration> get _pos => widget.position ?? _own!;

  // [live] can change while mounted (radio, Jam): made when first needed.
  void _ensureOwn() {
    if (widget.position != null || widget.live || _own != null) return;
    _own = SmoothPosition()..followPlayer(ref);
  }

  @override
  void initState() {
    super.initState();
    _ensureOwn();
  }

  @override
  void didUpdateWidget(RingProgress old) {
    super.didUpdateWidget(old);
    if (widget.live && _drag != null) {
      // The gesture recognizer is gone: its end never comes.
      _drag = null;
      Future.microtask(() => _dragNotifier.set(null));
    }
    _ensureOwn();
    _own?.bindTickerMode(context);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _own?.bindTickerMode(context);
  }

  /// Fraction under the finger while dragging; the seek happens on release.
  double? _drag;
  bool _focused = false;

  // Same step for the keyboard and for screen readers.
  static const _step = Duration(seconds: 5);

  void _seekTo(Duration d) {
    // Hold the target until the player answers, as the bar does.
    final p = widget.position ?? _own;
    if (p is SmoothPosition) p.jumpTo(d);
    widget.onSeek != null
        ? widget.onSeek!(d)
        : ref.read(playerControllerProvider).seek(d);
  }

  Duration? _readDuration() =>
      widget.duration ?? ref.read(durationProvider).value;

  late final SeekDrag _dragNotifier = ref.read(seekDragProvider.notifier);

  @override
  void dispose() {
    // Closed mid-drag: the elapsed time must not stay on the finger.
    if (_drag != null) Future.microtask(() => _dragNotifier.set(null));
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final size = widget.size;
    final inner = RingProgress.innerSize(size, stroke: widget.stroke);
    // Own layer: position ticks re-record the ring only, not the cover.
    // IgnorePointer sits here, below the slider Semantics: above it, Flutter 3.50
    // blocks the node's increase/decrease actions (TalkBack swipes).
    final page = Scaffold.maybeOf(context)?.widget.backgroundColor;
    final arc = ringArcColor(cc, page != null && page.a == 1 ? page : cc.bg);
    Widget paint({Duration? dur, double? fixed, bool paused = false}) => IgnorePointer(
      child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: RingPainter(
          progress: fixed,
          position: fixed == null && !widget.live ? _pos : null,
          duration: dur,
          arc: arc,
          rest: cc.text.withValues(alpha: 0.3),
          pearl: Color.lerp(arc, cc.text, 0.5)!,
          paused: paused,
          stroke: widget.stroke,
        ),
      ),
      ),
    );
    final ring = widget.live
        ? paint()
        : Consumer(
            builder: (_, ref, _) {
              final dur = widget.duration ?? ref.watch(durationProvider).value;
              // The bar's drag counts too: both show the same fraction.
              final drag = _drag ?? ref.watch(seekDragProvider);
              final paused = widget.paused ?? !(ref.watch(isPlayingProvider).value ?? false);
              final ringPaint = paint(dur: dur, fixed: drag, paused: paused);
              if (!widget.seekable || dur == null || dur <= Duration.zero) {
                return ringPaint;
              }
              Duration clamp(Duration d) =>
                  d < Duration.zero ? Duration.zero : (d > dur ? dur : d);
              // Only the semantics node rebuilds on a tick, not the painter.
              return ValueListenableBuilder<Duration>(
                valueListenable: _pos,
                child: ringPaint,
                builder: (_, pos, child) {
                  final shown = drag == null ? pos : dur * drag;
                  return Semantics(
                    slider: true,
                    label: context.l10n.seekPosition,
                    value:
                        '${formatDuration(shown.inMilliseconds)} / '
                        '${formatDuration(dur.inMilliseconds)}',
                    increasedValue: formatDuration(
                      clamp(shown + _step).inMilliseconds,
                    ),
                    decreasedValue: formatDuration(
                      clamp(shown - _step).inMilliseconds,
                    ),
                    onIncrease: () => _seekTo(clamp(shown + _step)),
                    onDecrease: () => _seekTo(clamp(shown - _step)),
                    child: child,
                  );
                },
              );
            },
          );
    Widget body = SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ExcludeSemantics(
            child: ClipOval(
              child: SizedBox.square(dimension: inner, child: widget.child),
            ),
          ),
          // Above the cover so the playhead dot is not clipped by it; taps
          // still reach the cover.
          ring,
        ],
      ),
    );
    if (widget.seekable && !widget.live) {
      body = Focus(
        onFocusChange: (f) => setState(() => _focused = f),
        onKeyEvent: (_, e) {
          final step = switch (e.logicalKey) {
            LogicalKeyboardKey.arrowRight => _step,
            LogicalKeyboardKey.arrowLeft => -_step,
            _ => null,
          };
          if (step == null || e is KeyUpEvent) return KeyEventResult.ignored;
          final dur = _readDuration();
          if (dur == null || dur <= Duration.zero) {
            return KeyEventResult.ignored;
          }
          final to = _pos.value + step;
          _seekTo(to < Duration.zero ? Duration.zero : (to > dur ? dur : to));
          return KeyEventResult.handled;
        },
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border:
                _focused &&
                    FocusManager.instance.highlightMode ==
                        FocusHighlightMode.traditional
                ? Border.all(color: cc.accent, width: 2)
                : null,
          ),
          child: _gestures(body),
        ),
      );
    }
    if (!widget.seekable || widget.live) {
      return ExcludeSemantics(child: RepaintBoundary(child: body));
    }
    // The seek band reaches 48 dp out from the cover edge, past the drawing.
    final pad = _band - (size - inner) / 2;
    return _WideHit(pad: pad, child: RepaintBoundary(child: body));
  }

  Widget _gestures(Widget body) {
    final size = widget.size;
    final inner = RingProgress.innerSize(size, stroke: widget.stroke);
    return RawGestureDetector(
      // The ring no longer takes hits itself (it sits above the cover).
      behavior: HitTestBehavior.opaque,
      gestures: {
        _RingSeekRecognizer:
            GestureRecognizerFactoryWithHandlers<_RingSeekRecognizer>(
              () => _RingSeekRecognizer(size, inner),
              (r) {
                r
                  ..size = size
                  ..inner = inner
                  ..onFraction = (f) {
                    setState(() => _drag = f);
                    _dragNotifier.set(f);
                  }
                  ..onEnd = (commit) {
                    final f = _drag;
                    setState(() => _drag = null);
                    _dragNotifier.set(null);
                    final dur = _readDuration();
                    if (commit && f != null && dur != null) {
                      _seekTo(dur * f);
                    }
                  };
              },
            ),
      },
      child: body,
    );
  }
}

/// Width of the seek band, measured outwards from the cover edge.
const _band = 48.0;

/// Wins the arena at once for a touch on the ring band (from the cover edge,
/// 48 dp wide) so the cover's swipe and the sheet drag do not take it;
/// touches elsewhere, the cover included, are ignored.
class _RingSeekRecognizer extends OneSequenceGestureRecognizer {
  _RingSeekRecognizer(this.size, this.inner);

  double size, inner;
  void Function(double fraction)? onFraction;
  void Function(bool commit)? onEnd;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    final c = Offset(size / 2, size / 2);
    final d = (event.localPosition - c).distance - inner / 2;
    if (d < 0 || d > _band) return;
    startTrackingPointer(event.pointer, event.transform);
    resolve(GestureDisposition.accepted);
    onFraction?.call(RingPainter.fractionAt(event.localPosition - c));
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      onFraction?.call(
        RingPainter.fractionAt(
          event.localPosition - Offset(size / 2, size / 2),
        ),
      );
    } else if (event is PointerUpEvent) {
      onEnd?.call(true);
      stopTrackingPointer(event.pointer);
    } else if (event is PointerCancelEvent) {
      onEnd?.call(false);
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  String get debugDescription => 'ring seek';

  @override
  void didStopTrackingLastPointer(int pointer) {}
}

/// Hit-tests [pad] dp past its own bounds (the position is clamped onto them
/// for the child), so a touch just outside the drawing still reaches it.
class _WideHit extends SingleChildRenderObjectWidget {
  const _WideHit({required this.pad, super.child});

  final double pad;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWideHit(pad);

  @override
  void updateRenderObject(BuildContext context, _RenderWideHit r) =>
      r.pad = pad;
}

class _RenderWideHit extends RenderProxyBox {
  _RenderWideHit(this.pad);

  double pad;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!(Offset.zero & size).inflate(pad).contains(position)) return false;
    return super.hitTest(
      result,
      position: Offset(
        position.dx.clamp(0.0, size.width - 0.01),
        position.dy.clamp(0.0, size.height - 0.01),
      ),
    );
  }
}

/// Open ring with the gap at top right: a thin [rest] line, the [arc] on the
/// played part and the pearl at its tip, a clear gap of one [stroke] off both
/// (the rule of `BrokenRingPainter`). [progress] null paints the whole arc in
/// [arc] with no pearl.
class RingPainter extends CustomPainter {
  const RingPainter({
    required this.progress,
    required this.arc,
    required this.rest,
    required this.stroke,
    Color? pearl,
    this.paused = false,
    this.position,
    this.duration,
  }) : pearl = pearl ?? arc,
       super(repaint: position);

  /// Fixed fraction (null: whole arc, no dot) unless [position] is given.
  final double? progress;

  /// When set, the painter follows it by itself (`repaint:`): its ticks
  /// repaint the ring without rebuilding anything.
  final ValueListenable<Duration>? position;
  final Duration? duration;
  final Color arc, rest, pearl;
  final double stroke;

  /// A hollow pearl.
  final bool paused;
  double? get _progress =>
      position == null ? progress : ringProgress(position!.value, duration);

  static const _gap = 40 * math.pi / 180;
  static const _sweep = 2 * math.pi - _gap;
  static const _start = -math.pi / 4 + _gap / 2;

  /// Pearl radius, in the proportions of `BrokenRingPainter`.
  static double dotRadius(double stroke) => stroke * 1.25;

  /// Radius of the line in a ring of [size].
  static double radiusFor(double size, double stroke) =>
      size / 2 - (stroke <= CcDims.ringStroke ? dotRadius(stroke) : CcDims.playerRingInset);

  /// Angle from the pearl centre to the end of a line: the cap, the gap, the pearl.
  static double gapFor(double size, double stroke) =>
      (stroke * 1.5 + dotRadius(stroke)) / radiusFor(size, stroke);

  /// Shortest arc worth painting: a few px, below it the pearl stands alone.
  static const _minArc = 3.0;

  /// Playback fraction for a point [d] from the ring centre; the gap snaps to
  /// the nearer end.
  static double fractionAt(Offset d) {
    final a = (math.atan2(d.dy, d.dx) - _start) % (2 * math.pi);
    if (a <= _sweep) return a / _sweep;
    return a - _sweep < _gap / 2 ? 1.0 : 0.0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final r = radiusFor(side, stroke);
    final c = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: c, radius: r);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void draw(double from, double sweep, Color color, double width) =>
        canvas.drawArc(rect, from, sweep, false, line..color = color..strokeWidth = width);
    final p = _progress;
    // No position: [live], the arc is full. A duration still unknown paints the thin track only.
    if (p == null) return position == null ? draw(_start, _sweep, arc, stroke) : draw(_start, _sweep, rest, stroke / 2);
    final gap = gapFor(side, stroke);
    final a = _start + _sweep * p;
    final left = _start + _sweep - a - gap;
    if (left > 0) draw(a + gap, left, rest, stroke / 2);
    final played = a - gap - _start;
    if (played * r >= _minArc) draw(_start, played, arc, stroke);
    final dot = Paint()..color = pearl;
    if (paused) {
      dot
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke / 2;
    }
    canvas.drawCircle(
      c + Offset(math.cos(a), math.sin(a)) * r,
      dotRadius(stroke),
      dot,
    );
  }

  @override
  bool shouldRepaint(RingPainter o) =>
      o.progress != progress ||
      o.position != position ||
      o.duration != duration ||
      o.arc != arc ||
      o.rest != rest ||
      o.pearl != pearl ||
      o.paused != paused ||
      o.stroke != stroke;
}

/// The still accent dot of the track that is playing or paused.
class NowPlayingDot extends StatelessWidget {
  const NowPlayingDot({super.key, this.size = 8});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.nowPlaying,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.cc.accent,
        shape: BoxShape.circle,
      ),
    ),
  );
}
