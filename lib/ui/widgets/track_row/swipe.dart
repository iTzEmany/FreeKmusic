part of '../track_row.dart';

/// A swipe to the right that asks to queue [child]'s song; the row follows
/// the finger up to 60 % of its width and always comes back. One that starts
/// at the left edge belongs to the system back gesture and does nothing (D-59).
class SwipeToQueue extends StatefulWidget {
  const SwipeToQueue({
    super.key,
    required this.swipeKey,
    required this.onQueue,
    required this.child,
  });

  final String swipeKey;
  final VoidCallback onQueue;
  final Widget child;

  @override
  State<SwipeToQueue> createState() => _SwipeToQueueState();
}

class _SwipeToQueueState extends State<SwipeToQueue> {
  double _dx = 0;
  bool _dragging = false, _fromEdge = false;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final edge = math.max(48.0, media.systemGestureInsets.left + 24);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return Listener(
          onPointerDown: (e) => _fromEdge = e.position.dx < edge,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (_) => setState(() => _dragging = true),
            onHorizontalDragUpdate: (d) {
              if (_fromEdge) return; // the system back gesture owns it
              setState(
                () => _dx = (_dx + d.delta.dx).clamp(0.0, w * _maxSwipe),
              );
            },
            onHorizontalDragEnd: (_) => _end(w),
            onHorizontalDragCancel: () => _end(w, cancelled: true),
            child: Semantics(
              customSemanticsActions: {
                CustomSemanticsAction(label: CatalogAction.queue.label(context.l10n)):
                    widget.onQueue,
              },
              child: Stack(
                children: [
                  if (_dx > 0)
                    Positioned.fill(
                      child: Container(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: CcDims.gap24),
                        color: context.cc.surface2,
                        child: Icon(
                          CatalogAction.queue.icon,
                          color: context.cc.accentSoft,
                        ),
                      ),
                    ),
                  AnimatedContainer(
                    duration: _dragging
                        ? Duration.zero
                        : const Duration(milliseconds: 150),
                    transform: Matrix4.translationValues(_dx, 0, 0),
                    child: widget.child,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _end(double w, {bool cancelled = false}) {
    final queue = !cancelled && !_fromEdge && _dx >= w * 0.3;
    setState(() {
      _dx = 0;
      _dragging = false;
    });
    if (queue) widget.onQueue();
  }
}

/// How far a row follows the swipe, as a share of its width.
const _maxSwipe = 0.6;
