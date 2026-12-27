import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../../core/theme/cc_colors.dart';
import 'focus_ring_button.dart';
import 'motion.dart';

class BlockItem<T> {
  const BlockItem({required this.value, this.icon, required this.label});
  final T value;
  final IconData? icon;
  final String label;
}

/// A row of blocks with icon and label; the selected one is filled with
/// [CcColors.text]. When the row does not fit (large text) it becomes 2x2, or
/// two stacked blocks; [compact] rows scroll instead.
class SegmentedBlocks<T> extends StatelessWidget {
  const SegmentedBlocks({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.compact = false,
    this.wrap = false,
    this.radius = CcDims.chipRadius,
    this.idleWeight = FontWeight.w500,
    this.track = false,
  });

  final List<BlockItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;

  /// Text-only chips painted [_compactHeight] tall inside a 48 dp tap area.
  final bool compact;

  /// [compact] chips go on a second row instead of scrolling.
  final bool wrap;

  /// Statistiche and Temi e sfondi keep 12 (their approved mockups), and with
  /// it their own fill: none on one line, `surface1` when stacked.
  final double radius;

  /// Label weight of the blocks not picked; those two screens keep 700.
  final FontWeight idleWeight;

  /// The mockups' `.seg`: the blocks sit on one `surface2` track, the picked
  /// one raised to `surface3`, its label in the text colour.
  final bool track;

  static const _compactHeight = 40.0;
  static const _compactInset = (48 - _compactHeight) / 2;

  static const _gap = 8.0;
  static const _trackPad = 3.0;

  double get _space => track ? 0 : _gap;

  Color _idleFill(CcColors cc) => radius == CcDims.chipRadius ? cc.surface2 : cc.surface1;

  BorderRadius get _radius => BorderRadius.circular(radius);

  Widget _block(
    BuildContext context,
    BlockItem<T> item, {
    required bool paint,
  }) {
    final cc = context.cc;
    final on = item.value == selected;
    final fg = track ? (on ? cc.text : cc.textMuted) : (on ? cc.bg : cc.text);
    final fill = track
        ? (on ? cc.surface3 : Colors.transparent)
        : (on ? cc.text : _idleFill(cc));
    final block = Semantics(
      button: true,
      selected: on,
      label: item.label,
      excludeSemantics: true,
      onTap: () => onChanged(item.value),
      child: PressScale(
        child: FocusRing(
          radius: _radius,
          child: Material(
            color: paint ? fill : Colors.transparent,
            borderRadius: _radius,
            child: InkWell(
              borderRadius: _radius,
              onTap: () => onChanged(item.value),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: compact
                      ? _compactHeight
                      : (item.icon == null ? 48 : 64),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? CcDims.gap12 : CcDims.gap4,
                    vertical: compact ? 0 : CcDims.gap8,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (item.icon != null)
                        Icon(
                          item.icon,
                          size: 22,
                          color: on ? fg : cc.textMuted,
                        ),
                      Text(
                        item.label,
                        maxLines: compact ? 1 : 4,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        // Weight too, not only the fill, marks the choice.
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: fg,
                          fontWeight: on ? FontWeight.w700 : idleWeight,
                          fontVariations: [FontVariation.weight((on ? FontWeight.w700 : idleWeight).value.toDouble())],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!compact) return block;
    // The tap area is the full 48 dp; only the middle is painted.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(item.value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _compactInset),
        child: block,
      ),
    );
  }

  /// Width of the longest single word among the labels, as [Text] lays it out.
  double _widestWord(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    var widest = 0.0;
    for (final word in items.expand((e) => e.label.split(' '))) {
      final p = TextPainter(
        text: TextSpan(text: word, style: style),
        textScaler: scaler,
        textDirection: dir,
      )..layout();
      widest = widest > p.width ? widest : p.width;
      p.dispose();
    }
    return widest;
  }

  @override
  Widget build(BuildContext context) {
    final n = items.length;
    if (compact && wrap) {
      return Wrap(spacing: _gap, children: [for (final it in items) _block(context, it, paint: true)]);
    }
    if (compact) {
      // One row of intrinsic-width chips, same font size; it scrolls when it overflows (F-713).
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (i, it) in items.indexed) ...[
              if (i > 0) const SizedBox(width: _gap),
              _block(context, it, paint: true),
            ],
          ],
        ),
      );
    }
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final blocks = LayoutBuilder(
      builder: (context, c) {
        // 8 = horizontal padding of [_block]; a word wider than that would break.
        if (n > 1 &&
            ((n > 2 && c.maxWidth / n < 72 * scale) ||
                _widestWord(context) > (c.maxWidth - _space * (n - 1)) / n - 8)) {
          Widget line(Iterable<BlockItem<T>> its) => Row(
            children: [
              for (final (i, it) in its.indexed) ...[
                if (i > 0) SizedBox(width: _space),
                Expanded(child: _block(context, it, paint: true)),
              ],
            ],
          );
          final half = (n + 1) ~/ 2;
          return Column(
            children: [
              IntrinsicHeight(child: line(items.take(half))),
              const SizedBox(height: _gap),
              IntrinsicHeight(child: line(items.skip(half))),
            ],
          );
        }
        final cc = context.cc;
        final w = (c.maxWidth - _space * (n - 1)) / n;
        final index = items.indexWhere((e) => e.value == selected);
        return Stack(
          children: [
            if (!track)
              Positioned.fill(
                child: Row(
                  // Stretched, or the childless boxes are 0 high; the giro-natale
                  // screens keep them that way (no fill on one line).
                  crossAxisAlignment: radius == CcDims.chipRadius
                      ? CrossAxisAlignment.stretch
                      : CrossAxisAlignment.center,
                  children: [
                    for (var i = 0; i < n; i++) ...[
                      if (i > 0) const SizedBox(width: _gap),
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: _idleFill(cc),
                            borderRadius: _radius,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (index >= 0)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: w,
                child: AnimatedSlide(
                  offset: Offset(index * (w + _space) / w, 0),
                  duration: ccDuration(context, CcMotion.enter),
                  curve: CcMotion.curveIn,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: track ? cc.surface3 : cc.text,
                      borderRadius: _radius,
                    ),
                  ),
                ),
              ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < n; i++) ...[
                    if (i > 0) SizedBox(width: _space),
                    Expanded(child: _block(context, items[i], paint: false)),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
    if (!track) return blocks;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.cc.surface2,
        borderRadius: BorderRadius.circular(radius + 2),
      ),
      child: Padding(padding: const EdgeInsets.all(_trackPad), child: blocks),
    );
  }
}
