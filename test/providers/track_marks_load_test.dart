import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_marks_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/review_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// F-306: the marks notifiers start empty and load from track_user_marks; a write made before the load ends is
// neither undone by the load nor lost on the empty state.
void main() {
  late AppDatabase db;
  late SettingsStore store;
  late ProviderContainer c;
  late TrackMarksRepository repo;
  late int a, b;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = SettingsStore(await SharedPreferences.getInstance());
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackMarksRepository(db);
    Future<int> track(String n) => db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    a = await track('a');
    b = await track('b');
    c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      settingsStoreProvider.overrideWithValue(store),
    ]);
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  test('a removal made before the load is not undone by it', () async {
    await repo.setMark(a, TrackMark.reviewDismissed, true);
    await c.read(reviewDismissedProvider.notifier).remove({a});
    await pumpEventQueue();
    expect(c.read(reviewDismissedProvider), isEmpty);
    expect(await repo.marked(TrackMark.reviewDismissed), isEmpty);
  });

  test('an add made before the load keeps what the database has', () async {
    await repo.setMark(a, TrackMark.reviewDismissed, true);
    await c.read(reviewDismissedProvider.notifier).add({b});
    await pumpEventQueue();
    expect(c.read(reviewDismissedProvider), {a, b});
  });

  test('setSynced writes the database both ways, and a switch-on before the load stays', () async {
    final n = c.read(unsyncedLyricsProvider.notifier);
    await n.setSynced(a, false);
    expect(await repo.marked(TrackMark.lyricsUnsynced), {a});
    final fresh = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      settingsStoreProvider.overrideWithValue(store),
    ]);
    addTearDown(fresh.dispose);
    await fresh.read(unsyncedLyricsProvider.notifier).setSynced(a, true);
    await pumpEventQueue();
    expect(fresh.read(unsyncedLyricsProvider), isEmpty);
    expect(await repo.marked(TrackMark.lyricsUnsynced), isEmpty);
  });

  test('set(id, false) on a fresh hand-written notifier still writes', () async {
    await TrackMarksRepository(db, prefs: () => store).setMark(a, TrackMark.lyricsHandWritten, true);
    await c.read(handWrittenLyricsProvider.notifier).set(a, false);
    await pumpEventQueue();
    expect(await repo.marked(TrackMark.lyricsHandWritten), isEmpty);
    expect(store.readHandWrittenLyrics(), isEmpty);
    expect(c.read(handWrittenLyricsProvider), isEmpty);
  });

  test('a transliteration removed before the load does not come back', () async {
    await repo.setRomanization(a, 'typed');
    await c.read(manualRomanizationProvider.notifier).setText(a, null);
    await pumpEventQueue();
    expect(c.read(manualRomanizationProvider), isEmpty);
    expect(await repo.romanizations(), isEmpty);
  });
}
