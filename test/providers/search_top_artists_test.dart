// Fase 265 (265.7): «I tuoi artisti più ascoltati», last 90 days of the local history.
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/providers/clock_provider.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/search_top_artists_provider.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('90 days before the injected clock; a later listen does not re-read it', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    Future<int> track(String artist) => db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/$artist.mp3', title: artist, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, artist: Value(artist)));
    final history = PlayHistoryRepository(db);
    final recent = await track('Elisa'), old = await track('Mina');
    final now = DateTime(2026, 11, 16, 12);
    await history.start(recent, now.subtract(const Duration(days: 89)).millisecondsSinceEpoch, msPlayed: 60000);
    await history.start(old, now.subtract(const Duration(days: 91)).millisecondsSinceEpoch, msPlayed: 60000);

    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(() => now),
    ]);
    addTearDown(c.dispose);
    c.read(navIndexProvider.notifier).set(NavTab.search.index);
    var reads = 0;
    c.listen(searchTopArtistsProvider, (_, n) => n.hasValue && !n.isLoading ? reads++ : null);
    expect((await c.read(searchTopArtistsProvider.future)).map((a) => a.name), ['Elisa']);

    await history.start(old, now.millisecondsSinceEpoch, msPlayed: 60000);
    await pumpEventQueue();
    expect(reads, 1);

    // Leaving the tab and coming back reads again.
    c.read(navIndexProvider.notifier).set(NavTab.home.index);
    await pumpEventQueue();
    c.read(navIndexProvider.notifier).set(NavTab.search.index);
    expect((await c.read(searchTopArtistsProvider.future)).map((a) => a.name), ['Elisa', 'Mina']);
  });
}
