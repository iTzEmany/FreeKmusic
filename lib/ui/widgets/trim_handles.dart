import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/text/trim_time.dart';
import '../theme/tokens.dart';

/// One second: the step of the ± buttons, the screen-reader actions and the arrow keys.
const trimStepMs = 1000;

/// Shift + arrow key.
const trimBigStepMs = 10000;

const _hit = 48.0; // handle tap target (width)
const _row = 56.0; // handle tap target (height)
const _labelRoom = 28.0; // above the handles: the times
const _knobW = 8.0, _knobH = 36.0;
const _playedH = 8.0, _outsideH = 4.0;
const _labelFlip = 56.0; // a time that would not fit beside its handle goes to the other side

/// The whole file as one bar with the played part in accent and the two handles on it (R-381).
/// [onStart]/[onEnd] get the new point in milliseconds, already a whole second; the owner clamps it.
class TrimBar extends StatelessWidget {
  const TrimBar({
    super.key,
    required this.durationMs,
    required this.startMs,
    required this.endMs,
    required this.onStart,
    required this.onEnd,
    required this.startLabel,
    required this.endLabel,
  });

  final int durationMs, startMs, endMs;
  final ValueChanged<int> onStart, onEnd;
  final String startLabel, endLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return SizedBox(
      height: _labelRoom + _row,
      child: LayoutBuilder(
        builder: (_, box) {
          final w = box.maxWidth;
          // Half a handle of room at each end keeps the whole 48 dp target inside the bar's box (it takes touches there only).
          const pad = _hit / 2;
          final inner = w - _hit;
          double x(int ms) => pad + (durationMs <= 0 ? 0 : inner * ms / durationMs);
          final xs = x(startMs), xe = x(endMs);
          Widget band(double left, double right, double h, Color color) => Positioned(
            left: left,
            width: (right - left).clamp(0, w),
            top: _labelRoom + (_row - h) / 2,
            height: h,
            child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(CcDims.rBar))),
          );
          // Handles closer than a target apart share the gap: the start one takes its left half, the end one the right half,
          // and each time is written on the free outer side (hidden when that side has no room).
          final close = xe - xs < _hit;
          final startRoom = xs - pad >= _labelFlip, endRoom = w - pad - xe >= _labelFlip;
          final crowded = xe - xs < 2 * _labelFlip;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              band(pad, xs, _outsideH, c.textFaint),
              band(xe, w - pad, _outsideH, c.textFaint),
              band(xs, xe, _playedH, c.accent),
              TrimHandle(label: startLabel, valueMs: startMs, x: xs, trackWidth: inner, durationMs: durationMs, labelBefore: crowded || startRoom, showLabel: !crowded || startRoom, half: close ? -1 : 0, onChanged: onStart),
              TrimHandle(label: endLabel, valueMs: endMs, x: xe, trackWidth: inner, durationMs: durationMs, labelBefore: !crowded && !endRoom, showLabel: !crowded || endRoom, half: close ? 1 : 0, onChanged: onEnd),
            ],
          );
        },
      ),
    );
  }
}

/// A draggable point: 48 dp wide, drag, arrow keys (1 s, Shift 10 s) and the screen reader's
/// increase/decrease (1 s) with the value read as a time (R-400).
class TrimHandle extends StatefulWidget {
  const TrimHandle({
    super.key,
    required this.label,
    required this.valueMs,
    required this.x,
    required this.trackWidth,
    required this.durationMs,
    required this.labelBefore,
    this.showLabel = true,
    this.half = 0,
    required this.onChanged,
  });

  final String label;
  final int valueMs, durationMs;

  /// Centre of the handle in the bar's box, and the width the points span.
  final double x, trackWidth;

  /// The time is written to the left of the handle (else to the right).
  final bool labelBefore, showLabel;

  /// -1 / 1: only the left / right half of the 48 dp target takes touches (two handles on top of each other); 0: all of it.
  final int half;
  final ValueChanged<int> onChanged;

  @override
  State<TrimHandle> createState() => _TrimHandleState();
}

class _TrimHandleState extends State<TrimHandle> {
  final _node = FocusNode();
  bool _focused = false;
  double _drag = 0;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  int _whole(num ms) => (ms / trimStepMs).round() * trimStepMs;

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final step = HardwareKeyboard.instance.isShiftPressed ? trimBigStepMs : trimStepMs;
    if (e.logicalKey == LogicalKeyboardKey.arrowRight || e.logicalKey == LogicalKeyboardKey.arrowUp) {
      widget.onChanged(widget.valueMs + step);
    } else if (e.logicalKey == LogicalKeyboardKey.arrowLeft || e.logicalKey == LogicalKeyboardKey.arrowDown) {
      widget.onChanged(widget.valueMs - step);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(color: c.text, fontFeatures: const [FontFeature.tabularFigures()]);
    final time = formatTrimTime(widget.valueMs);
    return Positioned(
      left: widget.x - _hit / 2,
      width: _hit,
      top: 0,
      height: _labelRoom + _row,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The time is part of the handle's own node (no second node to read).
          Positioned(
            top: 0,
            height: _labelRoom,
            // A label of any width hangs off the handle's edge, away from the bar's end.
            left: widget.labelBefore ? null : _hit / 2 + CcDims.gap8,
            right: widget.labelBefore ? _hit / 2 + CcDims.gap8 : null,
            child: ExcludeSemantics(child: widget.showLabel ? Text(time, style: style, softWrap: false) : const SizedBox.shrink()),
          ),
          Positioned(
            top: _labelRoom,
            left: widget.half == 1 ? _hit / 2 : 0,
            width: widget.half == 0 ? _hit : _hit / 2,
            height: _row,
            child: Semantics(
              slider: true,
              label: widget.label,
              value: time,
              increasedValue: formatTrimTime(widget.valueMs + trimStepMs),
              decreasedValue: formatTrimTime(widget.valueMs - trimStepMs),
              onIncrease: () => widget.onChanged(widget.valueMs + trimStepMs),
              onDecrease: () => widget.onChanged(widget.valueMs - trimStepMs),
              child: Focus(
                focusNode: _node,
                onKeyEvent: _key,
                onFocusChange: (f) => setState(() => _focused = f),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // A touch or click gives the keys to this handle.
                  onTapDown: (_) => _node.requestFocus(),
                  onHorizontalDragStart: (_) => _drag = widget.valueMs.toDouble(),
                  onHorizontalDragUpdate: (d) {
                    if (widget.trackWidth <= 0) return;
                    _drag += d.delta.dx * widget.durationMs / widget.trackWidth;
                    widget.onChanged(_whole(_drag));
                  },
                  child: Align(
                    alignment: Alignment(-widget.half.toDouble(), 0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.text,
                        borderRadius: BorderRadius.circular(CcDims.rChip),
                        boxShadow: _focused ? [BoxShadow(color: c.accent, spreadRadius: CcDims.gap2)] : null,
                      ),
                      child: const SizedBox(width: _knobW, height: _knobH),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
