import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/folder_repository.dart';
import 'package:codecore/data/repositories/library_check_repository.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// «Rimuovi cartella» hides the folder's tracks (D-882); adding it again brings them back.
void main() {
  late AppDatabase db;
  late FolderRepository folders;
  late TrackRepository tracks;
  late Folder music;
  late Folder rock;
  late Folder pop;

  Future<int> add(Folder f, String path, String name, {bool missing = false}) => db.into(db.tracks).insert(TracksCompanion.insert(
    path: path, title: name, albumKey: 'k|$name', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
    folderId: Value(f.id), missing: Value(missing), artist: const Value('A'), album: Value('Al $name'),
  ));

  // What a scan of [f] does for a file it finds.
  Future<void> scan(Folder f, String path) => tracks.upsertBatch([
    TracksCompanion.insert(path: path, title: 't', albumKey: 'x', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, folderId: Value(f.id)),
  ]);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    folders = FolderRepository(db);
    tracks = TrackRepository(db);
    music = await folders.add('/music');
    rock = await folders.add('/music/rock'); // nested in /music
    pop = await folders.add('/pop');
  });
  tearDown(() => db.close());

  test('adding a folder never hides a row that is under no folder (the app adds the default folder at start)', () async {
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/elsewhere/x.mp3', title: 'x', albumKey: 'k|x', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    await folders.add('/new');
    final row = await (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();
    expect([row.hiddenByFolder, row.missing], [false, false]);
  });

  test('remove hides the rows: none deleted, out of views and the Check, history kept; re-add brings them back', () async {
    final jazz = await folders.add('/jazz'); // no other registered folder holds it
    final r1 = await add(jazz, '/jazz/r1.mp3', 'r1');
    final p1 = await add(pop, '/pop/p1.mp3', 'p1');
    final lost = await add(pop, '/pop/lost.mp3', 'lost', missing: true);
    final pl = PlaylistRepository(db);
    final plId = await pl.create('mine');
    await pl.addTracks(plId, [r1, p1]);
    await tracks.setFavoriteMany([r1], true);
    await db.into(db.plays).insert(PlaysCompanion.insert(trackId: r1, playedAt: 5));
    final check = LibraryCheckRepository(db, SettingsStore(await (() async { SharedPreferences.setMockInitialValues({}); return SharedPreferences.getInstance(); })()));
    expect(await tracks.watchCount().first, 2);

    await folders.remove(jazz.id);

    expect(await db.select(db.tracks).get(), hasLength(3));
    final row = await tracks.getById(r1);
    expect((row!.folderId, row.hiddenByFolder, row.missing, row.isFavorite), (null, true, true, true));
    expect(await tracks.watchCount().first, 1);
    expect((await LibraryQueries(db).watchAlbums().first).map((a) => a.title), ['Al p1']);
    expect((await tracks.watchMissing().first).map((t) => t.id), [lost], reason: 'a hidden row is not a lost file');
    expect((await check.rows(LibraryCheckSection.missing)).map((t) => t.id), [lost]);
    expect((await check.counts(withDuplicates: false))[LibraryCheckSection.missing], 1);
    expect((await check.summary()).total, 2);
    expect(await db.select(db.playlistTracks).get(), hasLength(2), reason: 'the playlist keeps its entries');
    expect(await db.select(db.plays).get(), hasLength(1));

    final again = await folders.add('/jazz'); // the folder is added again and scanned
    await scan(again, '/jazz/r1.mp3');
    final back = (await tracks.getById(r1))!;
    expect((back.folderId, back.hiddenByFolder, back.missing, back.isFavorite), (again.id, false, false, true));
    expect(await tracks.watchCount().first, 2);
    expect(await db.select(db.plays).get(), hasLength(1));
    expect(await db.select(db.tracks).get(), hasLength(3), reason: 'found by path, no duplicate row');
  });

  test('nested: removing the child gives its rows to the registered parent that holds them (not hidden)', () async {
    final top = await add(music, '/music/top.mp3', 'top');
    final deep = await add(rock, '/music/rock/deep.mp3', 'deep');

    await folders.remove(rock.id);
    expect((await tracks.getById(top))!.folderId, music.id);
    final row = (await tracks.getById(deep))!;
    expect((row.folderId, row.hiddenByFolder, row.missing), (music.id, false, false));
    expect(await tracks.watchCount().first, 2);
  });

  test('nested: removing the parent gives rows inside a registered child to the child; the others are hidden', () async {
    final top = await add(music, '/music/top.mp3', 'top');
    final inRock = await add(music, '/music/rock/x.mp3', 'x'); // the parent scan walked the child too

    await folders.remove(music.id);
    final kept = (await tracks.getById(inRock))!;
    expect((kept.folderId, kept.hiddenByFolder, kept.missing), (rock.id, false, false));
    final gone = (await tracks.getById(top))!;
    expect((gone.folderId, gone.hiddenByFolder, gone.missing), (null, true, true));
  });

  test('remove leaves episode and stream rows holding that folder id untouched', () async {
    final ep = await add(pop, '/pop/ep.mp3', 'ep');
    final st = await add(pop, '/pop/st.mp3', 'st');
    await db.customStatement('UPDATE tracks SET kind = 1 WHERE id = ?', [ep]);
    await db.customStatement('UPDATE tracks SET kind = 2 WHERE id = ?', [st]);

    await folders.remove(pop.id);
    for (final id in [ep, st]) {
      final t = (await tracks.getById(id))!;
      expect((t.folderId, t.hiddenByFolder, t.missing), (pop.id, false, false));
    }
  });

  test('re-adding the folder brings hidden rows back at once; a file deleted meanwhile shows as not found', () async {
    final found = await add(pop, '/pop/found.mp3', 'found');
    final deleted = await add(pop, '/pop/deleted.mp3', 'deleted');
    final outside = await add(pop, '/popular/o.mp3', 'o');
    await folders.remove(pop.id);

    final again = await folders.add('/pop');
    for (final id in [found, deleted]) {
      final t = (await tracks.getById(id))!;
      expect((t.folderId, t.hiddenByFolder, t.missing), (again.id, false, true), reason: 'missing until the scan finds it');
    }
    expect((await tracks.getById(outside))!.hiddenByFolder, true, reason: '/pop does not hold /popular');

    await scan(again, '/pop/found.mp3');
    expect((await tracks.getById(found))!.missing, false);
    expect((await tracks.watchMissing().first).map((t) => t.id), [deleted], reason: 'it can be forgotten or relinked');
  });
}
