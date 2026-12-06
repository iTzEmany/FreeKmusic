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
    final s = sure.clamp(limits.min + minGap, limits.max).toDouble();
    final r = review.clamp(limits.min, s - minGap).toDouble();
    return MatchThresholds(sure: s, review: r);
  }
}
