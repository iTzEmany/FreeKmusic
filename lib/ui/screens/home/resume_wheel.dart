import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';

/// Builds the tile of item [i]: [size] is its diameter now, [t] runs from 0 (centre) to 1
/// (on the arc); [toCenter] brings it to the middle (null when the wheel does not turn
/// or the tile is the middle one); [angle] is its position on the wheel in degrees.
typedef WheelTile = Widget Function(
  int i,
  double size,
  double t,
  VoidCallback? toCenter,
  double angle,
);

/// «Riprendi» as a wheel (D-1059): the item in the middle is big, the others sit on an
/// arc and come round by dragging sideways, the ‹ › buttons, the arrow keys, a tap on a
/// side tile or the scroll actions of the screen reader. Hand-written (D-1058).
/// The title of the middle item is read big under the wheel.
class ResumeWheel extends StatefulWidget {
  const ResumeWheel({
    super.key,
    required this.ids,
    required this.titles,
    required this.subtitles,
    required this.tile,
    required this.action,
    this.initial = 0,
    this.list,
  });

  /// One stable identity per item: the wheel keeps the same item in the middle when the
  /// list changes or is reordered (titles are not unique).
  final List<String> ids;
  final List<String> titles, subtitles;
  final WheelTile tile;

  /// The button between ‹ and › for the item in the middle.
  final Widget Function(int center) action;
  final int initial;

  /// Desktop: the full list, right of the wheel when there is room, else under it; gets the
  /// middle item and a way to bring one there.
  final Widget Function(int center, ValueChanged<int> goTo)? list;

  @override
  State<ResumeWheel> createState() => _ResumeWheelState();
}

const _w = 328.0, _h = 268.0, _cy = 152.0, _r = 114.0;
const _coreSize = resumeWheelCoreSize, _tileSize = 60.0;

/// The cover is built once at this size and scaled by the tile: a new size every frame
/// would decode the image again (the cache key is the size).
const resumeWheelCoreSize = 108.0;

/// Width of the wheel with its focus border: a tile never gets below 48 dp (60 x 0.8).
const _wheelW = _w + 4;
const _gap = CcDims.gap16;

/// The list needs this much beside the wheel, else it goes under it.
const _listMinW = 200.0;

const _target48 = BoxConstraints(minWidth: 48, minHeight: 48);

/// Drag distance (dp, on screen) that turns the wheel by one item.
const _pxPerItem = 70.0;

/// A release carries the wheel for this long at the speed of the finger (the mockup's
/// feel: a flick of 1000 dp/s goes ~3.7 items), at most [_maxFling] items.
const _flingSeconds = 0.26;
const _maxFling = 3.0;

/// Below this speed (dp/s) the release is a placement, not a flick: snap to the nearest item.
const _minFlingSpeed = 300.0;

class _ResumeWheelState extends State<ResumeWheel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  /// Where the wheel is heading (and what the title shows): set when a move is decided,
  /// never while the finger is still moving, so a screen reader hears one announcement.
  late int _target;
  bool _focused = false;

  /// How much the surrounding box shrinks the wheel (1 = full size).
  double _scale = 1;

  int get _n => widget.titles.length;
  bool get _turns => _n > 2;
  int get _centre => _mod(_target, _n);

  static int _mod(int a, int n) => ((a % n) + n) % n;

  @override
  void initState() {
    super.initState();
    _target = widget.initial.clamp(0, math.max(0, _n - 1));
    _c = AnimationController.unbounded(vsync: this, value: _target.toDouble())
      ..addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(ResumeWheel old) {
    super.didUpdateWidget(old);
    if (old.ids.isEmpty) return;
    final was = old.ids[_mod(_target, old.ids.length)];
    final now = widget.ids.indexOf(was);
    // The item in the middle stays there; if it is gone the position stays (clamped).
    final target = now >= 0 ? now : _mod(_target, _n);
    if (now != _mod(_target, old.ids.length) || _n != old.ids.length) {
      _c.stop();
      _target = target;
      _c.value = target.toDouble();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _go(int target) {
    if (!_turns) return;
    _target = target;
    _c.animateTo(
      target.toDouble(),
      duration: ccDuration(context, CcMotion.sheet),
      curve: CcMotion.curveIn,
    );
  }

  void _step(int by) => _go(_target + by);

  void _toCenter(int i) {
    var d = _mod(i - _centre, _n);
    if (d > _n / 2) d -= _n;
    _go(_target + d);
  }

  void _dragUpdate(DragUpdateDetails d) {
    _c.value -= d.delta.dx / (_pxPerItem * _scale);
  }

  void _dragEnd(DragEndDetails d) {
    // Inertia: a flick carries the wheel a few items further, then it snaps.
    final v = d.primaryVelocity ?? 0;
    final fling = v.abs() < _minFlingSpeed
        ? 0.0
        : (-v * _flingSeconds / (_pxPerItem * _scale)).clamp(
            -_maxFling,
            _maxFling,
          );
    _go((_c.value + fling).round());
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (!_turns || e is KeyUpEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
      _step(1);
    } else if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _step(-1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final c = _centre;
    final order = List.generate(_n, (i) => i);
    final geo = [for (final i in order) _geometry(i)];
    // The middle is painted last, over the tiles that pass by it.
    order.sort((a, b) => geo[b].t.compareTo(geo[a].t));
    final wheel = Semantics(
      container: true,
      explicitChildNodes: true,
      label: l.resumeWheelLabel(_n),
      onScrollLeft: _turns ? () => _step(1) : null,
      onScrollRight: _turns ? () => _step(-1) : null,
      child: Focus(
        onKeyEvent: _key,
        onFocusChange: (f) => setState(() => _focused = f),
        child: GestureDetector(
          // The scroll actions of the wheel node above step by one item; the detector's own
          // would jump by a screenful and never snap.
          excludeFromSemantics: true,
          onHorizontalDragStart: _turns ? (_) => _c.stop() : null,
          onHorizontalDragUpdate: _turns ? _dragUpdate : null,
          onHorizontalDragEnd: _turns ? _dragEnd : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(CcDims.rCard),
              border: Border.all(
                color: _focused ? cc.accent : Colors.transparent,
                width: 2,
              ),
            ),
            child: SizedBox(
              width: _w,
              height: _h,
              child: Stack(
                children: [
                  for (final i in order)
                    Positioned(
                      key: ValueKey(widget.ids[i]),
                      left: geo[i].x - geo[i].d / 2,
                      top: geo[i].y - geo[i].d / 2,
                      width: geo[i].d,
                      height: geo[i].d,
                      child: widget.tile(
                        i,
                        geo[i].d,
                        geo[i].t,
                        _turns && geo[i].t >= .5 ? () => _toCenter(i) : null,
                        geo[i].a,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final list = widget.list;
        final side = list != null && box.maxWidth >= _wheelW + _gap + _listMinW;
        _scale = math.min(1.0, (side ? _wheelW : box.maxWidth) / _wheelW);
        final main = _main(context, wheel, c);
        if (list == null) return main;
        final full = list(c, _toCenter);
        if (!side) {
          return Column(children: [main, const SizedBox(height: _gap), full]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: _wheelW, child: main),
            const SizedBox(width: _gap),
            Expanded(child: full),
          ],
        );
      },
    );
  }

  Widget _main(BuildContext context, Widget wheel, int c) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final cc = context.cc;
    final scaler = MediaQuery.textScalerOf(context);
    final ts = text.titleMedium!;
    final twoLines = 2 * scaler.scale(ts.fontSize ?? 16) * (ts.height ?? 1.5);
    return Column(
      children: [
        FittedBox(fit: BoxFit.scaleDown, child: wheel),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_turns)
                IconButton(
                  tooltip: l.resumePrev,
                  constraints: _target48,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => _step(-1),
                ),
              widget.action(c),
              if (_turns)
                IconButton(
                  tooltip: l.resumeNext,
                  constraints: _target48,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => _step(1),
                ),
            ],
          ),
        ),
        const SizedBox(height: CcDims.gap8),
        // The live region announces the new middle item once the wheel is sent there.
        Semantics(
          liveRegion: true,
          child: AnimatedSwitcher(
            duration: ccDuration(context, CcMotion.enter),
            child: Column(
              key: ValueKey(widget.ids[c]),
              children: [
                // Two lines kept free: Home below does not jump with the title.
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: twoLines),
                  child: Text(
                    widget.titles[c],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: ts,
                  ),
                ),
                Text(
                  widget.subtitles[c],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: cc.textMuted),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Where item [i] sits: the middle (t 0) blends into the arc (t 1), which runs
  /// from the first item round to the last, a step of 360/n each.
  ({double x, double y, double d, double t, double a}) _geometry(int i) {
    final step = 360.0 / _n;
    final p = (i - _c.value) % _n;
    final double t, a;
    if (p < 1) {
      t = p;
      a = _lerp(180, step, t);
    } else if (p > _n - 1) {
      t = _n - p;
      a = _lerp(180, (_n - 1) * step, t);
    } else {
      t = 1;
      a = step * p;
    }
    final rad = a * math.pi / 180;
    return (
      x: _w / 2 - _r * math.sin(rad) * t,
      y: _cy + _r * math.cos(rad) * t,
      d: _lerp(_coreSize, _tileSize, t),
      t: t,
      a: a,
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}
