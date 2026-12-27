import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

const _cut = 3.0;

/// The seek bar cut where each chapter begins ([marks]: fractions of the episode).
class ChapterTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  const ChapterTrackShape(this.marks);

  final List<double> marks;

  /// The stretches between the marks, in fractions, leaving out marks on the ends.
  static List<(double, double)> segments(List<double> marks) {
    final at = [0.0, ...marks.where((m) => m > 0 && m < 1), 1.0];
    return [for (var i = 0; i < at.length - 1; i++) (at[i], at[i + 1])];
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final radius = Radius.circular(rect.height / 2);
    final played = Paint()..color = sliderTheme.activeTrackColor!;
    final rest = Paint()..color = sliderTheme.inactiveTrackColor!;
    final parts = segments(marks);
    for (var i = 0; i < parts.length; i++) {
      final left = rect.left + rect.width * parts[i].$1;
      final right = rect.left + rect.width * parts[i].$2 - (i < parts.length - 1 ? _cut : 0);
      if (right <= left) continue;
      final part = RRect.fromLTRBR(left, rect.top, right, rect.bottom, radius);
      context.canvas.drawRRect(part, rest);
      if (thumbCenter.dx <= left) continue;
      context.canvas
        ..save()
        ..clipRRect(part)
        ..drawRect(Rect.fromLTRB(left, rect.top, thumbCenter.dx, rect.bottom), played)
        ..restore();
    }
  }

  @override
  bool operator ==(Object other) => other is ChapterTrackShape && listEquals(other.marks, marks);

  @override
  int get hashCode => Object.hashAll(marks);
}
