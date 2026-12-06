import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/track_marks_repository.dart';
import 'settings_store_provider.dart';

// Kept apart from database_providers.dart (which re-exports them) so the settings notifiers can reach the database
// without joining the providers' import cycle.

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.production();
  ref.onDispose(db.close);
  return db;
});

/// Per-track user data in the database, also written to the preferences (F-306, double write).
final trackMarksRepositoryProvider = Provider<TrackMarksRepository>(
  (ref) => TrackMarksRepository(ref.watch(databaseProvider), prefs: () => ref.read(settingsStoreProvider)),
);
