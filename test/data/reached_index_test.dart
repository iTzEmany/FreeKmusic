import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LibraryQueries q;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    q = LibraryQueries(db);
  });
  tearDown(() => db.close());

  Future<int> add(String album, int disc, int number, {bool ignored = false}) => db.into(db.tracks).insert(
    TracksCompanion.insert(
      path: '/m/$album$disc$number.mp3',
      title: 't$disc$number',
      albumKey: album,
      format: 'mp3',
      sizeBytes: 1,
      mtimeMs: 1,
      addedAt: 1,
      discNumber: Value(disc),
      trackNumber: Value(number),
      ignored: Value(ignored),
    ),
  );

  test('album: place in disc/number order, 0 when the track is gone or in no list', () async {
    final b2 = await add('a|x', 1, 2);
    final c1 = await add('a|x', 2, 1);
    final b1 = await add('a|x', 1, 1);
    final gone = await add('a|x', 1, 3, ignored: true);
    expect(await q.reachedIndexInAlbum('a|x', b1), 1);
    expect(await q.reachedIndexInAlbum('a|x', b2), 2);
    expect(await q.reachedIndexInAlbum('a|x', c1), 3);
    expect(await q.reachedIndexInAlbum('a|x', gone), 0);
    expect(await q.reachedIndexInAlbum('a|x', 999), 0);
  });

  test('playlist: place by position, 0 when the track left it', () async {
    final pl = await db.into(db.playlists).insert(PlaylistsCompanion.insert(name: 'P', createdAt: 0));
    final t1 = await add('k', 1, 1), t2 = await add('k', 1, 2), t3 = await add('k', 1, 3);
    await db.into(db.playlistTracks).insert(PlaylistTracksCompanion.insert(playlistId: pl, trackId: t3, position: 0));
    await db.into(db.playlistTracks).insert(PlaylistTracksCompanion.insert(playlistId: pl, trackId: t1, position: 1));
    expect(await q.reachedIndexInPlaylist(pl, t3), 1);
    expect(await q.reachedIndexInPlaylist(pl, t1), 2);
    expect(await q.reachedIndexInPlaylist(pl, t2), 0);
  });
}
