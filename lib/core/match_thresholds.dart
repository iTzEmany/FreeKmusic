const sureThreshold = 0.80;
const reviewThreshold = 0.55;

/// The two cut-offs the user may move in the advanced settings; [review] must
/// stay at least [minGap] under [sure].
class MatchThresholds {
  const MatchThresholds({
    this.sure = sureThreshold,
    this.review = reviewThreshold,
  });

  static const minGap = 0.05;
  static const limits = (min: 0.30, max: 0.98);

  final double sure, review;

  /// Keeps both inside the limits and [review] below [sure] by [minGap].
  MatchThresholds clamped() {
    final s = sure.clamp(_round(limits.min + minGap), limits.max).toDouble();
    final r = review.clamp(limits.min, _round(s - minGap)).toDouble();
    return MatchThresholds(sure: s, review: r);
  }

  /// [clamped] leaves this pair as it is (a pair that can be kept as received).
  bool get isLegal {
    final c = clamped();
    return c.sure == sure && c.review == review;
  }

  // 0.6 - 0.05 is 0.5499999999999999: without this a legal 0.6 / 0.55 would be rewritten.
  static double _round(double v) => (v * 1e6).roundToDouble() / 1e6;
}
