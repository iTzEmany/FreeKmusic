import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';

/// Bars of the time played in each day or month, drawn by hand: no package.
/// [axisOf] is the text under each bar; only every N-th is drawn, N chosen from
/// [steps] (the first that fits the column width and text size), by
/// [showAxis]`(index, N)`. [valueOf] is the text of a bar when touched and for
/// TalkBack; null means the bar cannot be selected (a day in the future).
/// Touch, drag or the two buttons pick a bar (the latest one at first); the
/// choice goes away with the widget (give it a new key per period). The same
/// values are offered as a list under the chart.
class StatsBars extends StatefulWidget {
  const StatsBars({
    super.key,
    required this.values,
    required this.axisOf,
    required this.steps,
    required this.showAxis,
    required this.valueOf,
    this.semanticsLabel,
  });

  final List<int> values;
  final List<String> axisOf;
  final List<int> steps;
  final bool Function(int index, int step) showAxis;
  final List<String?> valueOf;
  final String? semanticsLabel;

  @override
  State<StatsBars> createState() => _StatsBarsState();
}

class _StatsBarsState extends State<StatsBars> {
  int? _selected;

  /// The last bar that can be picked: today, or the end of a past period.
  int get _last => widget.valueOf.lastIndexWhere((v) => v != null);

  void _pick(double dx, double width) {
    final n = widget.values.length;
    if (n == 0 || width <= 0) return;
    _select((dx / width * n).floor().clamp(0, n - 1));
  }

  void _select(int i) {
    if (i >= 0 && i < widget.values.length && widget.valueOf[i] != null) {
      setState(() => _selected = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    final style = theme.labelSmall!.copyWith(color: cc.textMuted);
    final dir = Directionality.of(context);
    final band = scaler.scale(22);
    // The widest axis text decides how many bars share one label.
    final widest = widget.axisOf.fold('', (a, b) => b.length > a.length ? b : a);
    final probe = TextPainter(
      text: TextSpan(text: widest, style: style),
      textDirection: dir,
      textScaler: scaler,
    )..layout();
    final labelW = probe.width + 6;
    probe.dispose();
    final selected = _selected ?? _last;
    final shown = selected < 0 ? null : widget.valueOf[selected];
    return Column(
      children: [
        const SizedBox(height: CcDims.gap8),
        Semantics(
          label: widget.semanticsLabel,
          container: true,
          image: true,
          child: SizedBox(
            height: CcDims.statsBars + band,
            child: LayoutBuilder(
              builder: (context, box) {
                final slot = box.maxWidth / widget.values.length;
                final step = widget.steps.firstWhere(
                  (s) => s * slot >= labelW,
                  orElse: () => widget.steps.last,
                );
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // Tap on release, so a vertical scroll never selects a bar.
                  onTapUp: (d) => _pick(d.localPosition.dx, box.maxWidth),
                  onHorizontalDragStart: (d) => _pick(d.localPosition.dx, box.maxWidth),
                  onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, box.maxWidth),
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _BarsPainter(
                      values: widget.values,
                      color: cc.accent,
                      emptyColor: cc.surface3,
                      pickedColor: cc.text,
                      axis: widget.axisOf,
                      axisShown: [
                        for (var i = 0; i < widget.values.length; i++) widget.showAxis(i, step),
                      ],
                      valueLabels: widget.valueOf,
                      selected: selected,
                      labelStyle: style,
                      textDirection: dir,
                      textScaler: scaler,
                      band: band,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // The same choice by buttons: keyboard and switch access.
        Row(
          children: [
            IconButton(
              tooltip: l.statsBarPrevious,
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: selected > 0 ? () => _select(selected - 1) : null,
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(shown ?? '', textAlign: TextAlign.center, style: theme.titleSmall),
              ),
            ),
            IconButton(
              tooltip: l.statsBarNext,
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: selected < _last ? () => _select(selected + 1) : null,
            ),
          ],
        ),
        ExpansionTile(
          title: Text(l.statsTableToggle, style: theme.bodyMedium),
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: CcDims.gap8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          shape: const Border(),
          collapsedShape: const Border(),
          children: [
            for (final v in widget.valueOf.nonNulls)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
                child: Text(v, style: theme.bodyMedium),
              ),
          ],
        ),
      ],
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.values,
    required this.color,
    required this.emptyColor,
    required this.pickedColor,
    required this.axis,
    required this.axisShown,
    required this.valueLabels,
    required this.selected,
    required this.labelStyle,
    required this.textDirection,
    required this.textScaler,
    required this.band,
  });

  final List<int> values;
  final Color color, emptyColor, pickedColor;
  final List<String> axis;
  final List<bool> axisShown;
  final List<String?> valueLabels;
  final int selected;
  final TextStyle labelStyle;
  final TextDirection textDirection;
  final TextScaler textScaler;

  /// Height of the axis text row under the bars.
  final double band;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final plotH = size.height - band;
    final peak = values.reduce((a, b) => a > b ? a : b);
    final slot = size.width / values.length;
    final barW = (slot * 0.62).clamp(2.0, 28.0);
    for (var i = 0; i < values.length; i++) {
      final x = slot * i + (slot - barW) / 2;
      // A day with nothing played still shows a stub, so the axis reads.
      final h = peak == 0 || values[i] == 0
          ? 3.0
          : (values[i] / peak * (plotH - 4)).clamp(3.0, plotH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, plotH - h, barW, h),
          const Radius.circular(CcDims.rBar),
        ),
        Paint()..color = selected == i ? pickedColor : (values[i] > 0 ? color : emptyColor),
      );
      if (axisShown[i]) {
        final tp = TextPainter(
          text: TextSpan(text: axis[i], style: labelStyle),
          textDirection: textDirection,
          textScaler: textScaler,
        )..layout();
        tp.paint(canvas, Offset(slot * i + (slot - tp.width) / 2, plotH + 4));
        tp.dispose();
      }
    }
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    final slot = size.width / values.length;
    return [
      for (var i = 0; i < values.length; i++)
        if (valueLabels[i] != null)
          CustomPainterSemantics(
            rect: Rect.fromLTWH(slot * i, 0, slot, size.height),
            properties: SemanticsProperties(
              label: valueLabels[i],
              selected: selected == i,
              textDirection: textDirection,
            ),
          ),
    ];
  };

  @override
  bool shouldRebuildSemantics(_BarsPainter old) =>
      old.selected != selected || !listEquals(old.valueLabels, valueLabels);

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.values != values ||
      old.color != color ||
      old.emptyColor != emptyColor ||
      old.pickedColor != pickedColor ||
      old.selected != selected ||
      old.textScaler != textScaler ||
      !listEquals(old.axisShown, axisShown) ||
      old.axis != axis;
}
