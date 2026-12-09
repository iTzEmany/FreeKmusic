import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/repositories/lyrics_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

/// 181.7 step 4: `clearLyrics` and `restoreLyrics` (the undo of «Cancella il
/// testo») put back exactly what was there, flags included (D-471).
void main() {
  late AppDatabase db;
  late TrackRepository repo;
  late LyricsRepository lyricsRepo;
  late TrackWriteRepository trackWrites;
  late int id;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db);
    lyricsRepo = LyricsRepository(db);
    trackWrites = TrackWriteRepository(db);
    await trackWrites.upsertBatch([
      TracksCompanion.insert(path: '/a.mp3', title: 'A', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1)
    ]);
    id = (await repo.idForPath('/a.mp3'))!;
  });
  tearDown(() => db.close());

  Future<TrackEnrichData?> enrich() =>
      (db.select(db.trackEnrich)..where((e) => e.trackId.equals(id))).getSingleOrNull();

  test('clear then restore gives back both texts, the by-user flag and the «nothing found» marks', () async {
    await lyricsRepo.setLyrics(id, plain: 'la la', synced: '[00:01.00]la', byUser: true);
    await db.into(db.trackEnrich).insertOnConflictUpdate(TrackEnrichCompanion(
        trackId: Value(id), lyricsByUser: const Value(true), lyricsNoneAt: const Value(11), syncedNoneAt: const Value(22)));

    final snap = await lyricsRepo.clearLyrics(id);
    expect((snap.plain, snap.synced, snap.byUser, snap.noneAt, snap.syncedNoneAt), ('la la', '[00:01.00]la', true, 11, 22));
    final t = (await repo.getById(id))!;
    expect((t.lyricsPlain, t.lyricsSynced), (null, null));
    final e = (await enrich())!;
    expect((e.lyricsByUser, e.lyricsNoneAt, e.syncedNoneAt), (false, null, null));

    await lyricsRepo.restoreLyrics(id, snap);
    final back = (await repo.getById(id))!;
    expect((back.lyricsPlain, back.lyricsSynced), ('la la', '[00:01.00]la'));
    final e2 = (await enrich())!;
    expect((e2.lyricsByUser, e2.lyricsNoneAt, e2.syncedNoneAt), (true, 11, 22));
  });

  test('a track with no enrich row: clear reports byUser false, restore writes the texts and makes no enrich row', () async {
    await db.customStatement("UPDATE tracks SET lyrics_plain = 'x' WHERE id = $id");
    final snap = await lyricsRepo.clearLyrics(id);
    expect((snap.plain, snap.byUser, snap.noneAt), ('x', false, null));
    await lyricsRepo.restoreLyrics(id, snap);
    expect((await repo.getById(id))!.lyricsPlain, 'x');
    expect(await enrich(), isNull, reason: 'the update has no row to change; nothing is inserted');
  });

  test('restore overwrites what was typed after the clear (it is a plain overwrite, no merge)', () async {
    await lyricsRepo.setLyrics(id, plain: 'old', synced: null);
    final snap = await lyricsRepo.clearLyrics(id);
    await lyricsRepo.setLyrics(id, plain: 'new', synced: null, byUser: true);
    await lyricsRepo.restoreLyrics(id, snap);
    expect((await repo.getById(id))!.lyricsPlain, 'old');
    expect((await enrich())!.lyricsByUser, isFalse, reason: 'the snapshot says byUser false and wins');
  });

  test('restoring on a track that is gone changes nothing and does not throw', () async {
    final snap = await lyricsRepo.clearLyrics(id);
    await (db.delete(db.tracks)..where((t) => t.id.equals(id))).go();
    await lyricsRepo.restoreLyrics(id, snap);
    expect(await db.select(db.tracks).get(), isEmpty);
  });
}
