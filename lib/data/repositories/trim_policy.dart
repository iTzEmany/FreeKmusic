import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// What a trim does when the audio file behind it is replaced (R-395, D-1070).
class TrimPolicy {
  const TrimPolicy._();

  /// A new duration this far from the old one drops the trim.
  static const toleranceMs = 2000;

  /// The row change that removes [old]'s trim when the file now lasts [newDurationMs], dated [nowMs];
  /// null when there is no trim or the duration moved by [toleranceMs] or less.
  static TracksCompanion? onDurationChanged(Track old, int newDurationMs, int nowMs) {
    if (old.trimStartMs == null && old.trimEndMs == null) return null;
    if ((newDurationMs - old.durationMs).abs() <= toleranceMs) return null;
    return TracksCompanion(
      trimStartMs: const Value(null),
      trimEndMs: const Value(null),
      trimUpdatedAt: Value(nowMs),
    );
  }
}
