import 'package:material_ui/material_ui.dart';

import '../../../../core/daylist/daylist_filters.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../theme/tokens.dart';
import '../../daylist/daylist_labels.dart';
import 'daylist_slot_head.dart' show daylistChip;

/// Two handles over 60-200 BPM in steps of 5 and the three buttons that move them; a handle at an end is no limit.
/// A drag is written on release, a key or a screen reader step at once.
class DaylistTempoFilter extends StatefulWidget {
  const DaylistTempoFilter({super.key, required this.min, required this.max, required this.onChanged});

  final int? min, max;
  final void Function(int? min, int? max) onChanged;

  @override
  State<DaylistTempoFilter> createState() => _DaylistTempoFilterState();
}

class _DaylistTempoFilterState extends State<DaylistTempoFilter> {
  static const _lo = kDaylistBpmMin, _hi = kDaylistBpmMax, _step = kDaylistBpmStep;

  RangeValues? _drag;
  var _dragging = false;

  RangeValues get _values =>
      _drag ??
      RangeValues((widget.min ?? _lo).clamp(_lo, _hi).toDouble(), (widget.max ?? _hi).clamp(_lo, _hi).toDouble());

  void _write(RangeValues v) =>
      widget.onChanged(v.start <= _lo ? null : v.start.round(), v.end >= _hi ? null : v.end.round());

  /// One thumb for a screen reader: Flutter's own two have no name.
  Widget _thumb(String label, double value, double min, double max, int open, RangeValues Function(double) moved) {
    final l = context.l10n;
    // Only at its own end ([open]) is a handle without a limit: 60 as a maximum is a real bound.
    String say(double v) => v == open ? l.daylistBpmNoLimit : '${v.round()} BPM';
    final up = (value + _step).clamp(min, max), down = (value - _step).clamp(min, max);
    return Expanded(
      child: Semantics(
        container: true,
        slider: true,
        label: label,
        value: say(value),
        increasedValue: say(up),
        decreasedValue: say(down),
        onIncrease: () => _write(moved(up)),
        onDecrease: () => _write(moved(down)),
        child: const SizedBox.expand(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final v = _values;
    final min = v.start <= _lo ? null : v.start.round(), max = v.end >= _hi ? null : v.end.round();
    final small = text.bodySmall?.copyWith(color: cc.textMuted);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(daylistBpmText(l, min, max) ?? l.daylistBpmAll, style: text.headlineSmall),
          Stack(
            children: [
              ExcludeSemantics(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: cc.accent,
                    rangeTickMarkShape: const RoundRangeSliderTickMarkShape(tickMarkRadius: 0),
                    rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: CcDims.gap12),
                  ),
                  child: RangeSlider(
                    key: const ValueKey('daylist-bpm'),
                    min: _lo.toDouble(),
                    max: _hi.toDouble(),
                    divisions: (_hi - _lo) ~/ _step,
                    values: v,
                    onChangeStart: (_) => _dragging = true,
                    onChanged: (n) => _dragging ? setState(() => _drag = n) : _write(n),
                    onChangeEnd: (n) {
                      _dragging = false;
                      _write(n);
                      setState(() => _drag = null);
                    },
                  ),
                ),
              ),
              Positioned.fill(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _thumb(l.daylistBpmMinHandle, v.start, _lo.toDouble(), v.end, _lo, (n) => RangeValues(n, v.end)),
                    _thumb(l.daylistBpmMaxHandle, v.end, v.start, _hi.toDouble(), _hi, (n) => RangeValues(v.start, n)),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: CcDims.gap8,
            children: [Text(l.daylistBpmLowEnd(_lo), style: small), Text(l.daylistBpmHighEnd(_hi), style: small)],
          ),
          _presets(),
        ],
      ),
    );
  }

  Widget _presets() {
    final l = context.l10n;
    // In one row as in the mockup; large text wraps them.
    final fill = MediaQuery.textScalerOf(context).scale(10) < 13;
    final chips = [
      for (final (name, label, preset) in [
        ('slow', l.daylistBpmSlow, kDaylistBpmSlow),
        ('medium', l.daylistBpmMedium, kDaylistBpmMedium),
        ('fast', l.daylistBpmFast, kDaylistBpmFast),
      ])
        daylistChip(
          'daylist-bpm-$name',
          label,
          widget.min == preset.min && widget.max == preset.max,
          () => widget.min == preset.min && widget.max == preset.max
              ? widget.onChanged(null, null)
              : widget.onChanged(preset.min, preset.max),
          fill: fill,
        ),
    ];
    return fill
        ? Row(spacing: CcDims.gap8, children: [for (final c in chips) Expanded(child: c)])
        : Wrap(spacing: CcDims.gap8, runSpacing: CcDims.gap4, children: chips);
  }
}
