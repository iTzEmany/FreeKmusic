import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';

/// The golden History's «now»: Sunday 20 December 2026, evening.
final historyShotNow = DateTime(2026, 12, 20, 23);

/// Fixed listens of December 2026: full and empty days, and three in a row today.
Future<void> seedHistory(AppDatabase db, List<int> trackIds) async {
  const perDay = [12, 9, 0, 15, 22, 30, 8, 11, 0, 14, 19, 26, 7, 10, 17, 12, 6, 9, 22, 14];
  final repo = PlayHistoryRepository(db);
  for (final (i, plays) in perDay.indexed) {
    for (var n = 0; n < plays; n++) {
      // Newest first within a day: the first three are the same track.
      final track = trackIds[(n < 3 && i == 19 ? 0 : n + i) % trackIds.length];
      await repo.start(track, DateTime(2026, 12, i + 1, 21, 48 - n).millisecondsSinceEpoch, msPlayed: 230000);
    }
  }
}
