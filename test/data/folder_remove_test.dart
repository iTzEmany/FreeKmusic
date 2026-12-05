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

  test('remove hides the rows: none deleted, out of views and the Check, history kept; re-add brings them back', () async {
    final r1 = await add(rock, '/music/rock/r1.mp3', 'r1');
    final p1 = await add(pop, '/pop/p1.mp3', 'p1');
    final lost = await add(pop, '/pop/lost.mp3', 'lost', missing: true);
    final pl = PlaylistRepository(db);
    final plId = await pl.create('mine');
    await pl.addTracks(plId, [r1, p1]);
    await tracks.setFavoriteMany([r1], true);
    await db.into(db.plays).insert(PlaysCompanion.insert(trackId: r1, playedAt: 5));
    final check = LibraryCheckRepository(db, SettingsStore(await (() async { SharedPreferences.setMockInitialValues({}); return SharedPreferences.getInstance(); })()));
    expect(await tracks.watchCount().first, 2);

    await folders.remove(rock.id);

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

    await scan(rock, '/music/rock/r1.mp3'); // the folder is added again and scanned
    final back = (await tracks.getById(r1))!;
    expect((back.folderId, back.hiddenByFolder, back.missing, back.isFavorite), (rock.id, false, false, true));
    expect(await tracks.watchCount().first, 2);
    expect(await db.select(db.plays).get(), hasLength(1));
    expect(await db.select(db.tracks).get(), hasLength(3), reason: 'found by path, no duplicate row');
  });

  test('nested folders: removing the child hides only its rows; scanning the parent brings them back', () async {
    final top = await add(music, '/music/top.mp3', 'top');
    final deep = await add(rock, '/music/rock/deep.mp3', 'deep');

    await folders.remove(rock.id);
    expect((await tracks.getById(top))!.hiddenByFolder, false);
    expect((await tracks.getById(deep))!.hiddenByFolder, true);

    await scan(music, '/music/rock/deep.mp3'); // the parent's scan walks the subfolder too
    final back = (await tracks.getById(deep))!;
    expect((back.folderId, back.hiddenByFolder, back.missing), (music.id, false, false));
  });
}
