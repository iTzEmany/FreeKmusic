import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../widgets/shelf_scroller.dart';
import 'resume_progress.dart';

/// Side of the cover in the leading place and of every other one (mockup B).
const kResumeLead = 196.0, kResumeSmall = 116.0;
const _gap = CcDims.gap12;

/// Scroll distance that brings the next item to the leading place.
const kResumeStride = kResumeLead + _gap;

/// Above this side the title is the big one.
const _bigFrom = 156.0;
const _lineHeight = 1.25;

/// Extra shift of the items already passed: the one before the leading item ends off screen.
const _passed = CcDims.margin - _gap + 1;

/// What one item shows and does.
class ResumeSlot {
  const ResumeSlot({
    required this.key,
    required this.id,
    required this.title,
    required this.meta,
    required this.short,
    required this.label,
    required this.cover,
    required this.onTap,
    this.progress,
    this.live,
  });

  /// [key] names the place («resume-album»), [id] the thing: the leading item is kept by id.
  /// [meta] is the state line of a big card, [short] the one-line form of a small one.
  final String key, id, title, meta, short, label;

  /// Built once at [kResumeLead] and scaled: no new image decode while sizes change.
  final Widget cover;
  final VoidCallback? onTap;
  final double? progress;

  /// (queue index, queue length) when the queue plays this item.
  final (int, int)? live;
}

/// «Riprendi» as a carousel that grows (D-1446): the leading cover is big, each item grows
/// as it reaches the leading place, a release snaps to an item and any item, the last
/// too, can lead.
class ResumeCarousel extends StatefulWidget {
  const ResumeCarousel({super.key, required this.slots});

  final List<ResumeSlot> slots;

  @override
  State<ResumeCarousel> createState() => _ResumeCarouselState();
}

class _ResumeCarouselState extends State<ResumeCarousel> {
  ScrollController? _scroll;
  final _nodes = <String, FocusNode>{};

  /// The item an animated move is heading to: quick wheel notches add up, and a tapped
  /// item stays the target while the list reorders under it.
  String? _heading;

  /// Where the release in progress is snapping to.
  final _snap = _Snap();
  double _width = 0;

  int get _n => widget.slots.length;

  /// Two items that fit do not scroll.
  bool get _scrolls =>
      _n > 2 || (_n == 2 && _width < CcDims.margin * 2 + kResumeStride + kResumeSmall);

  double get _pos {
    final c = _scroll;
    if (c == null || !c.hasClients || !c.position.hasPixels) return 0;
    return c.position.pixels / kResumeStride;
  }

  int get _lead => _pos.round().clamp(0, _n - 1);

  FocusNode _node(String id) => _nodes.putIfAbsent(id, FocusNode.new);

  @override
  void didUpdateWidget(ResumeCarousel old) {
    super.didUpdateWidget(old);
    final ids = {for (final s in widget.slots) s.id};
    _nodes.removeWhere((id, node) {
      if (ids.contains(id)) return false;
      WidgetsBinding.instance.addPostFrameCallback((_) => node.dispose());
      return true;
    });
    final c = _scroll;
    if (old.slots.isEmpty || c == null || !c.hasClients || !c.position.hasPixels) return;
    final was = _pos.round().clamp(0, old.slots.length - 1);
    final scrolling = c.position.isScrollingNotifier.value;
    final snap = scrolling ? _snap.to : null;
    final moving =
        _heading ??
        (snap == null
            ? null
            : old.slots[(snap / kResumeStride).round().clamp(0, old.slots.length - 1)].id);
    // Untouched at the start the first item is shown, a newer one too. Once moved, the
    // leading item stays; if it is gone the position stays (clamped).
    final untouched = moving == null && !scrolling && c.position.pixels <= 1;
    final now = untouched
        ? 0
        : widget.slots.indexWhere((s) => s.id == (moving ?? old.slots[was].id));
    final target = _scrolls ? (now >= 0 ? now : was.clamp(0, _n - 1)) : 0;
    if (moving != null) {
      // A jump ends the running animation, which would else land on the old place.
      _heading = null;
      _snap.to = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && c.hasClients) c.jumpTo(target * kResumeStride);
      });
    } else if (target != was) {
      c.position.correctPixels(target * kResumeStride);
    }
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _go(int i) {
    final c = _scroll;
    if (c == null || !c.hasClients || !_scrolls) return;
    final at = i.clamp(0, _n - 1);
    final to = at * kResumeStride;
    final d = ccDuration(context, CcMotion.sheet);
    if (d == Duration.zero) {
      c.jumpTo(to);
    } else {
      final id = _heading = widget.slots[at].id;
      c.animateTo(to, duration: d, curve: CcMotion.curveIn).whenComplete(() {
        if (_heading == id) _heading = null;
      });
    }
  }

  /// One item per wheel notch: a plain offset would be snapped back. At an end the
  /// event is left to the page.
  void _wheel(PointerSignalEvent e) {
    final c = _scroll;
    if (e is! PointerScrollEvent || c == null || !c.hasClients || !_scrolls) return;
    final delta = e.scrollDelta.dx != 0 ? e.scrollDelta.dx : e.scrollDelta.dy;
    if (delta == 0) return;
    final heading = widget.slots.indexWhere((s) => s.id == _heading);
    final from = heading < 0 ? _lead : heading;
    final to = (from + delta.sign.toInt()).clamp(0, _n - 1);
    if (to == from) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) => _go(to));
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    final step = e.logicalKey == LogicalKeyboardKey.arrowRight
        ? 1
        : e.logicalKey == LogicalKeyboardKey.arrowLeft
        ? -1
        : 0;
    if (step == 0 || e is KeyUpEvent) return KeyEventResult.ignored;
    final at = widget.slots.indexWhere((s) => _nodes[s.id]?.hasFocus ?? false);
    final to = at + step;
    if (at < 0 || to < 0 || to >= _n) return KeyEventResult.ignored;
    _node(widget.slots[to].id).requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final big = text.titleMedium!.copyWith(height: _lineHeight);
    final small = text.titleSmall!.copyWith(height: _lineHeight);
    final meta = text.bodySmall!.copyWith(height: _lineHeight, color: context.cc.textMuted);
    final height = _height(big, small, meta);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) {
          _width = box.maxWidth;
          final instant = MediaQuery.disableAnimationsOf(context);
          return ShelfScroller(
            arrowsHeight: kResumeSmall,
            builder: (context, controller) {
              _scroll = controller;
              final view = SingleChildScrollView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                physics: !_scrolls
                    ? const NeverScrollableScrollPhysics()
                    : instant
                    ? _InstantSnapPhysics(_snap, parent: const ClampingScrollPhysics())
                    : _SnapPhysics(_snap, parent: const ClampingScrollPhysics()),
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerSignal: _wheel,
                  child: Focus(
                    canRequestFocus: false,
                    skipTraversal: true,
                    onKeyEvent: _key,
                    child: SizedBox(
                      // The last item can reach the leading place.
                      width: box.maxWidth + (_scrolls ? (_n - 1) * kResumeStride : 0),
                      height: height,
                      child: ListenableBuilder(
                        listenable: controller,
                        builder: (_, _) => _items(big, small, meta),
                      ),
                    ),
                  ),
                ),
              );
              return NotificationListener<ScrollEndNotification>(
                onNotification: (_) {
                  _snap.to = null;
                  return false;
                },
                child: view,
              );
            },
          );
        },
      ),
    );
  }

  /// The tallest any item gets, so nothing jumps while scrolling: each one is measured
  /// leading, small and on both sides of the title size change.
  double _height(TextStyle big, TextStyle small, TextStyle meta) {
    final base = DefaultTextStyle.of(context).style;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double measure(String text, TextStyle style, int lines, double width) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: base.merge(style)),
        strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
        textDirection: direction,
        textScaler: scaler,
        maxLines: lines,
        ellipsis: '\u2026',
      )..layout(maxWidth: width);
      final h = painter.height.ceilToDouble();
      painter.dispose();
      return h;
    }

    var tallest = 0.0;
    for (final s in widget.slots) {
      final bar = _hasBar(s) ? CcDims.gap6 + CcDims.gap4 : 0.0;
      for (final w in const [kResumeLead, _bigFrom + 1, _bigFrom, kResumeSmall]) {
        final leading = w > _bigFrom;
        final h =
            w +
            CcDims.gap6 +
            measure(s.title, leading ? big : small, 2, w) +
            measure(leading ? s.meta : s.short, meta, leading ? 2 : 1, w) +
            bar;
        if (h > tallest) tallest = h;
      }
    }
    return tallest + 1;
  }

  Widget _items(TextStyle big, TextStyle small, TextStyle meta) {
    final pos = _pos;
    var x = CcDims.margin;
    final children = <Widget>[];
    for (var i = 0; i < _n; i++) {
      final s = widget.slots[i];
      final d = (i - pos).clamp(0.0, 1.0);
      final w = kResumeLead + (kResumeSmall - kResumeLead) * d;
      children.add(
        Positioned(
          key: ValueKey(s.id),
          left: x - _passed * (pos - i).clamp(0.0, 1.0),
          top: 0,
          width: w,
          child: ResumeCard(
            key: ValueKey(s.id),
            slot: s,
            size: w,
            title: w > _bigFrom ? big : small,
            meta: meta,
            focusNode: _node(s.id),
            onFocus: () => _go(i),
            // It acts at once and comes to lead: what it resumes moves to the front.
            onTap: s.onTap == null
                ? null
                : () {
                    _go(i);
                    s.onTap!();
                  },
          ),
        ),
      );
      x += w + _gap;
    }
    return Stack(children: children);
  }
}

bool _hasBar(ResumeSlot s) => (s.progress ?? 0) > 0 || s.live != null;

/// One item: cover, title, state line and bar, one labelled button.
class ResumeCard extends StatefulWidget {
  const ResumeCard({
    super.key,
    required this.slot,
    required this.size,
    required this.title,
    required this.meta,
    required this.focusNode,
    required this.onFocus,
    required this.onTap,
  });

  final ResumeSlot slot;
  final double size;
  final TextStyle title, meta;
  final FocusNode focusNode;
  final VoidCallback onFocus;
  final VoidCallback? onTap;

  @override
  State<ResumeCard> createState() => _ResumeCardState();
}

class _ResumeCardState extends State<ResumeCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.slot;
    final leading = widget.size > _bigFrom;
    Widget line(String t, TextStyle style, [int lines = 2]) => Text(
      t,
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: style,
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
    );
    final body = InkWell(
      focusNode: widget.focusNode,
      borderRadius: BorderRadius.circular(CcDims.rGrid),
      onTap: widget.onTap,
      onFocusChange: (f) {
        setState(() => _focused = f);
        if (f) widget.onFocus();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(CcDims.rGrid),
              border: _focused ? Border.all(color: context.cc.accent, width: 2) : null,
            ),
            // The clip keeps the corner the same while the cover is scaled.
            child: ClipRRect(
              borderRadius: BorderRadius.circular(CcDims.rGrid),
              child: SizedBox.square(dimension: widget.size, child: FittedBox(child: s.cover)),
            ),
          ),
          const SizedBox(height: CcDims.gap6),
          line(s.title, widget.title),
          line(leading ? s.meta : s.short, widget.meta, leading ? 2 : 1),
          if (_hasBar(s)) ...[
            const SizedBox(height: CcDims.gap6),
            ResumeProgressBar(base: s.progress ?? 0, live: s.live),
          ],
        ],
      ),
    );
    return ResumeProgressSemantics(
      base: s.progress ?? 0,
      live: s.live,
      builder: (value) => Semantics(
        container: true,
        button: widget.onTap != null,
        label: s.label,
        value: value,
        onTap: widget.onTap,
        // Excluding the ink also hides its focus: said again here.
        focusable: widget.onTap != null,
        focused: _focused,
        excludeSemantics: true,
        child: body,
      ),
    );
  }
}

class _Snap {
  double? to;
}

/// A release is carried by its speed, then rests on an item.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics(this.snap, {super.parent});

  final _Snap snap;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapPhysics(snap, parent: buildParent(ancestor));

  double _target(ScrollMetrics position, double velocity) {
    final end = velocity.abs() < toleranceFor(position).velocity
        ? position.pixels
        : FrictionSimulation(0.135, position.pixels, velocity).finalX;
    return snap.to = ((end / kResumeStride).round() * kResumeStride).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (position.outOfRange) return super.createBallisticSimulation(position, velocity);
    final to = _target(position, velocity);
    if ((to - position.pixels).abs() < toleranceFor(position).distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      to,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => true;
}

/// Reduced motion: the release lands on its item at once.
class _InstantSnapPhysics extends _SnapPhysics {
  const _InstantSnapPhysics(super.snap, {super.parent});

  @override
  _InstantSnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _InstantSnapPhysics(snap, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final to = _target(position, velocity);
    return (to - position.pixels).abs() < toleranceFor(position).distance ? null : _Landed(to);
  }
}

class _Landed extends Simulation {
  _Landed(this.to);

  final double to;

  @override
  double x(double time) => to;

  @override
  double dx(double time) => 0;

  @override
  bool isDone(double time) => true;
}
