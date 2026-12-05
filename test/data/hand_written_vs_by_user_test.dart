import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/data/repositories/backup_queries.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Characterization (phase 181.5): two records of «lyrics typed by the user» that are never merged (no fusion in v29).
// `handWrittenLyrics` (prefs, track ids) says «typed in the editor» for the romanization; `track_enrich.lyrics_by_user` (DB) stops enrichment.
void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> track(String t) => db.into(db.tracks).insert(TracksCompanion.insert(
    path: '/m/$t.mp3', title: t, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, lyricsPlain: const Value('la'),
  ));

  Future<bool> byUser(int id) async => (await (db.select(db.trackEnrich)..where((e) => e.trackId.equals(id))).getSingleOrNull())?.lyricsByUser ?? false;

  test('setting one record does not set the other', () async {
    final a = await track('a'), b = await track('b');
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());

    await store.writeHandWrittenLyrics({a}); // what track_ops.saveLyricsText writes next to the DB flag
    expect(await byUser(a), isFalse, reason: 'the preference alone says nothing to the enrichment');

    await db.into(db.trackEnrich).insert(TrackEnrichCompanion.insert(trackId: Value(b), lyricsByUser: const Value(true)));
    expect(await byUser(b), isTrue);
    expect(store.readHandWrittenLyrics(), {a}, reason: 'the DB flag alone does not mark the track as typed in the editor');
  });

  test('they diverge: the DB flag survives a library change the preference ids do not follow, and the backup carries both apart', () async {
    final a = await track('a');
    await db.into(db.trackEnrich).insert(TrackEnrichCompanion.insert(trackId: Value(a), lyricsByUser: const Value(true)));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = SettingsStore(prefs);
    await store.writeHandWrittenLyrics({a, 999}); // 999: a track that no longer exists, nothing prunes it
    expect(store.readHandWrittenLyrics(), {a, 999});
    expect((await db.select(db.tracks).get()).map((t) => t.id), [a]);

    // The prefs set travels in settings.json (ids!) and, per track, as `handWritten` in user_data.json; the DB flag travels with the database.
    expect(settingsToJson(prefs)['handWrittenLyrics'], {'t': 'list', 'v': ['$a', '999']});
    final data = await collectUserData(db, handWritten: store.readHandWrittenLyrics());
    expect([for (final t in data.tracks) t.handWritten], [true]);
  });

  test('the DB flag alone never reaches user_data.json: «Unisci» cannot restore it, only the preference id travels', () async {
    final b = await track('b');
    await db.into(db.trackEnrich).insert(TrackEnrichCompanion.insert(trackId: Value(b), lyricsByUser: const Value(true)));
    final data = await collectUserData(db);
    expect([for (final t in data.tracks) (t.lyricsPlain, t.handWritten)], [('la', false)]);
  });
}
