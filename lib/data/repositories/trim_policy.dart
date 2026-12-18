import 'package:drift/drift.dart';

import '../db/app_database.dart';
import 'track_trim.dart';

/// What a trim does when the audio file behind it is replaced (R-395, D-1070).
class TrimPolicy {
  const TrimPolicy._();

  /// A new duration this far from the old one drops the trim.
  static const toleranceMs = 2000;

  /// The row change that removes [old]'s trim when the file now lasts [newDurationMs]. The date stays
  /// the old one: an automatic removal is not a user's, so a sync or backup must not carry it as one (R-397);
  /// null when there is no trim, a duration is unknown (0), or the duration moved by [toleranceMs] or less
  /// and the points still fit the new length (R-384: a shorter file can leave the end past it or under 5 s).
  static TracksCompanion? onDurationChanged(Track old, int newDurationMs) {
    if (old.trimStartMs == null && old.trimEndMs == null) return null;
    if (newDurationMs <= 0) return null;
    final moved = old.durationMs > 0 && (newDurationMs - old.durationMs).abs() > toleranceMs;
    if (!moved && checkTrim(old.trimStartMs, old.trimEndMs, newDurationMs) == null) return null;
    return const TracksCompanion(trimStartMs: Value(null), trimEndMs: Value(null));
  }
}
