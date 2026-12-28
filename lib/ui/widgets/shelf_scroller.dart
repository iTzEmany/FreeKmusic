import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Wraps a horizontal list (a shelf) for the mouse: arrows at the edges that
/// hide at the ends, the wheel scrolling sideways over the shelf, and dragging
/// with the mouse. The list must use the [controller] it is given.
class ShelfScroller extends StatefulWidget {
  const ShelfScroller({super.key, required this.builder, this.arrowsHeight});

  /// The arrows are centred on this much from the top (covers with text under them);
  /// null: on the whole shelf.
  final double? arrowsHeight;

  final Widget Function(BuildContext context, ScrollController controller)
  builder;

  @override
  State<ShelfScroller> createState() => _ShelfScrollerState();
}

class _ShelfScrollerState extends State<ShelfScroller> {
  final _controller = ScrollController();
  bool _canBack = false, _canForward = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onMetrics(Notification n) {
    final m = n is ScrollNotification
        ? n.metrics
        : n is ScrollMetricsNotification
        ? n.metrics
        : null;
    if (m == null || m.axis != Axis.horizontal) return false;
    final back = m.pixels > m.minScrollExtent + 0.5;
    final forward = m.pixels < m.maxScrollExtent - 0.5;
    if (back != _canBack || forward != _canForward) {
      // Notifications can arrive while the tree is building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _canBack = back;
            _canForward = forward;
          });
        }
      });
    }
    return false;
  }

  void _step(int dir) {
    final p = _controller.position;
    final to = (p.pixels + dir * p.viewportDimension * 0.8).clamp(
      p.minScrollExtent,
      p.maxScrollExtent,
    );
    final d = ccDuration(context, CcMotion.sheet);
    // animateTo refuses a zero duration (reduced motion).
    if (d == Duration.zero) return _controller.jumpTo(to);
    _controller.animateTo(to, duration: d, curve: Curves.easeOut);
  }

  // A plain (vertical) wheel moves the shelf, but only while it can move that
  // way: at an end the page scrolls as usual. A sideways delta is the list's.
  void _onSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || e.scrollDelta.dx != 0) return;
    if (!_controller.hasClients) return;
    final p = _controller.position;
    final target = (p.pixels + e.scrollDelta.dy).clamp(
      p.minScrollExtent,
      p.maxScrollExtent,
    );
    if (target == p.pixels) return;
    GestureBinding.instance.pointerSignalResolver.register(
      e,
      (_) => _controller.jumpTo(target),
    );
  }

  Widget _edge(BuildContext context, {required bool forward}) => Positioned(
    left: 0,
    right: 0,
    top: 0,
    height: widget.arrowsHeight,
    bottom: widget.arrowsHeight == null ? 0 : null,
    child: _arrow(context, forward: forward),
  );

  Widget _arrow(BuildContext context, {required bool forward}) {
    final cc = context.cc;
    final loc = MaterialLocalizations.of(context);
    return Align(
      alignment: forward ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
        child: IconButton.filled(
          tooltip: forward ? loc.nextPageTooltip : loc.previousPageTooltip,
          style: IconButton.styleFrom(
            minimumSize: const Size(36, 36),
            backgroundColor: cc.surface2,
            foregroundColor: cc.text,
          ),
          icon: Icon(
            forward ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
          ),
          onPressed: () => _step(forward ? 1 : -1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    return NotificationListener<Notification>(
      onNotification: _onMetrics,
      child: Listener(
        onPointerSignal: _onSignal,
        child: Stack(
          children: [
            ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                scrollbars: false,
                // `unknown` (Voice Access, adb) comes with the inherited ones.
                dragDevices: {...ScrollConfiguration.of(context).dragDevices, PointerDeviceKind.mouse},
              ),
              child: widget.builder(context, _controller),
            ),
            if (wide && _canBack) _edge(context, forward: false),
            if (wide && _canForward) _edge(context, forward: true),
          ],
        ),
      ),
    );
  }
}
