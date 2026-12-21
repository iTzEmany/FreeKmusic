import 'package:codecore/core/online/credits.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/credits_repository.dart';
import 'package:codecore/data/repositories/lyrics_repository.dart';
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/services/share/shared_file_import.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
  });

  Future<int> row({String? genre, String? lyrics}) => db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/t${DateTime(2020).millisecond}${genre ?? ''}.mp3', title: 'S', albumKey: 'k', format: 'mp3',
        sizeBytes: 1, mtimeMs: 1, addedAt: 1, genre: Value(genre), lyricsPlain: Value(lyrics)));

  Future<Track> get(int id) => (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();
  const meta = TrackMeta(year: 1999, genre: 'Rock', album: 'Alb', lyricsPlain: 'new', lyricsSynced: '[00:01.00]new', curiosities: 'tr');

  test('fills only the empty fields', () async {
    final id = await row(genre: 'Jazz');
    await fillEmptyFromMeta(db, CreditsRepository(db), id, meta);
    final t = await get(id);
    expect([t.year, t.genre, t.album, t.lyricsPlain, t.lyricsSynced, t.curiosities], [1999, 'Jazz', 'Alb', 'new', '[00:01.00]new', 'tr']);
  });

  test('a text the user wrote is never replaced, a text already there stays', () async {
    final id = await row(genre: 'x', lyrics: 'mine');
    await LyricsRepository(db).setLyrics(id, plain: 'mine', byUser: true);
    await fillEmptyFromMeta(db, CreditsRepository(db), id, meta);
    final t = await get(id);
    expect([t.lyricsPlain, t.lyricsSynced], ['mine', null]);
    expect(t.year, 1999);
  });

  test('an album regroups the row like a received tag does; an untagged folder mate stays', () async {
    final a = await row(genre: 'a'), b = await row(genre: 'b');
    await fillEmptyFromMeta(db, CreditsRepository(db), a, meta);
    expect((await get(a)).albumKey, '|alb');
    expect((await get(b)).albumKey, 'k');
  });

  test('an existing year stays, a lyrics text the user emptied stays empty, credits are saved once', () async {
    final id = await row(genre: 'x');
    await (db.update(db.tracks)..where((t) => t.id.equals(id))).write(const TracksCompanion(year: Value(1980)));
    await LyricsRepository(db).setLyrics(id, plain: '', byUser: true);
    final withCredits = TrackMeta(lyricsPlain: 'new', credits: [TrackCredit('Ann', 'guitar', 'deezer')]);
    final credits = CreditsRepository(db);
    await fillEmptyFromMeta(db, credits, id, TrackMeta(year: 1999, lyricsPlain: 'new', credits: withCredits.credits));
    final t = await get(id);
    expect([t.year, t.lyricsPlain ?? ''], [1980, '']);
    expect((await credits.creditsOf(id)).map((c) => c.name), ['Ann']);
  });
}
