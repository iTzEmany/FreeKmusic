import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import '../../../core/text/format_utils.dart';
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';

/// Minutes a scale line can be worth: whole minutes up to 20, then whole hours.
const _scaleSteps = [
  1, 2, 5, 10, 15, 20, 60, 120, 180, 300, 600, 1200, 1800, 3000, 6000, 12000, 18000, 30000, 60000, 120000, 180000, //
];

/// The lines above zero behind the bars: the smallest round [step] (ms) that
/// covers [peakMs] with three at most. Nothing played reads as 1 h, 2 h, 3 h.
({int step, int lines}) statsScale(int peakMs) {
  if (peakMs <= 0) return (step: 3600000, lines: 3);
  final minutes = _scaleSteps.firstWhere((m) => m * 180000 >= peakMs, orElse: () => _scaleSteps.last);
  return (step: minutes * 60000, lines: (peakMs / (minutes * 60000)).ceil());
}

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

  /// The scale labels and the bars; the labels sit in a gutter left of the plot.
  Widget _chart(BuildContext context, int selected) {
    final l = context.l10n;
    final cc = context.cc;
    final scaler = MediaQuery.textScalerOf(context);
    final style = Theme.of(context).textTheme.labelSmall!.copyWith(color: cc.textMuted);
    final dir = Directionality.of(context);
    final band = scaler.scale(22);
    Size measure(String text) {
      final p = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: dir,
        textScaler: scaler,
      )..layout();
      final size = p.size;
      p.dispose();
      return size;
    }

    final scale = statsScale(widget.values.fold(0, (a, b) => b > a ? b : a));
    final lineLabels = [
      for (var k = 0; k <= scale.lines; k++)
        switch (k * scale.step ~/ 60000) {
          0 => '0',
          final m when m < 60 => formatListened(l, m * 60000),
          final m => l.statsScaleHours(m ~/ 60),
        },
    ];
    final labelSizes = [for (final t in lineLabels) measure(t)];
    final gutter = labelSizes.fold(0.0, (w, s) => s.width > w ? s.width : w) + CcDims.gap6;
    // Half a label stands above the top line.
    final head = labelSizes.first.height / 2;
    // The widest axis text decides how many bars share one label.
    final widest = widget.axisOf.fold('', (a, b) => b.length > a.length ? b : a);
    final labelW = measure(widest).width + 6;
    return SizedBox(
      height: head + CcDims.statsBars + band,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth - gutter;
          final slot = width / widget.values.length;
          final step = widget.steps.firstWhere(
            (s) => s * slot >= labelW,
            orElse: () => widget.steps.last,
          );
          return Padding(
            padding: EdgeInsets.only(left: gutter, top: head),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Tap on release, so a vertical scroll never selects a bar.
              onTapUp: (d) => _pick(d.localPosition.dx, width),
              onHorizontalDragStart: (d) => _pick(d.localPosition.dx, width),
              onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, width),
              child: CustomPaint(
                size: Size.infinite,
                painter: _BarsPainter(
                  values: widget.values,
                  top: scale.lines * scale.step,
                  lineLabels: lineLabels,
                  gridColor: cc.text.withValues(alpha: CcDims.statsGridAlpha),
                  baseColor: cc.textMuted,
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
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final selected = _selected ?? _last;
    final shown = selected < 0 ? null : widget.valueOf[selected];
    return Column(
      children: [
        const SizedBox(height: CcDims.gap8),
        Semantics(
          label: widget.semanticsLabel,
          container: true,
          image: true,
          child: _chart(context, selected),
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
    required this.top,
    required this.lineLabels,
    required this.gridColor,
    required this.baseColor,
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

  /// The value of the highest scale line, and the text of each from zero up.
  final int top;
  final List<String> lineLabels;
  final Color gridColor, baseColor, color, emptyColor, pickedColor;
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
    _paintScale(canvas, size.width, plotH);
    final slot = size.width / values.length;
    final barW = (slot * 0.62).clamp(2.0, 28.0);
    for (var i = 0; i < values.length; i++) {
      final x = slot * i + (slot - barW) / 2;
      // A day with nothing played still shows a stub, so the axis reads.
      final h = values[i] == 0 ? 3.0 : (values[i] / top * plotH).clamp(3.0, plotH);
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

  void _paintScale(Canvas canvas, double width, double plotH) {
    final gap = plotH / (lineLabels.length - 1);
    for (var k = 0; k < lineLabels.length; k++) {
      final y = plotH - gap * k;
      canvas.drawRect(
        Rect.fromLTWH(0, y, width, k == 0 ? 2 : 1),
        Paint()..color = k == 0 ? baseColor : gridColor,
      );
      final tp = TextPainter(
        text: TextSpan(text: lineLabels[k], style: labelStyle),
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout();
      // Very large text: every second (third) label, never one over another.
      if (k % (tp.height / gap).ceil() == 0) {
        tp.paint(canvas, Offset(-CcDims.gap6 - tp.width, y - tp.height / 2));
      }
      tp.dispose();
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
      !listEquals(old.lineLabels, lineLabels) ||
      old.gridColor != gridColor ||
      old.color != color ||
      old.emptyColor != emptyColor ||
      old.pickedColor != pickedColor ||
      old.selected != selected ||
      old.textScaler != textScaler ||
      !listEquals(old.axisShown, axisShown) ||
      old.axis != axis;
}
