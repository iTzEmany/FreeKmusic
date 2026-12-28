import 'package:codecore/core/artist_credits.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stats_queries.dart';
import 'package:codecore/data/repositories/filter_counts_repository.dart';
import 'package:codecore/data/rules/rule_ast.dart';
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

TracksCompanion t(String path, String album, String artist, String key,
        {int? track, String? albumArtist}) =>
    TracksCompanion.insert(
      path: path,
      title: path,
      albumKey: key,
      format: 'mp3',
      sizeBytes: 1,
      mtimeMs: 1,
      addedAt: 1,
      album: Value(album),
      artist: Value(artist),
      albumArtist: Value(albumArtist),
      trackNumber: Value(track),
      durationMs: const Value(1000),
    );

void main() {
  late AppDatabase db;
  late LibraryQueries q;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    q = LibraryQueries(db);
    await TrackWriteRepository(db).upsertBatch([
      t('/1', 'Greatest Hits', 'Queen', 'queen|greatest hits', track: 2),
      t('/2', 'Greatest Hits', 'Queen', 'queen|greatest hits', track: 1),
      t('/3', 'Greatest Hits', 'ABBA', 'abba|greatest hits'),
      t('/4', 'Mix', 'A', 'unknown|/mix'),
      t('/5', 'Mix', 'B', 'unknown|/mix'),
    ]);
  });
  tearDown(() => db.close());

  test('watchCount leaves out missing and hidden tracks, also for favourites', () async {
    final repo = TrackRepository(db);
    final trackWrites = TrackWriteRepository(db);
    final ids = [for (final p in ['/1', '/2', '/3']) (await repo.byPath(p))!.id];
    await trackWrites.setFavoriteMany(ids, true);
    await trackWrites.markMissing({'/1'}, true);
    await trackWrites.setIgnored({ids[1]}, true);
    expect(await repo.watchCount().first, 3);
    expect(await repo.watchCount(favoritesOnly: true).first, 1);
  });

  test('rows hidden by «Rimuovi cartella» are out of the list, search, albums and count', () async {
    final repo = TrackRepository(db);
    await db.customStatement("UPDATE tracks SET hidden_by_folder = 1, missing = 1 WHERE path = '/3'");
    expect((await repo.watchTracks().first).map((r) => r.path), isNot(contains('/3')));
    expect(await repo.watchTracks(query: '/3').first, isEmpty);
    expect((await q.watchAlbums().first).where((a) => a.artist == 'ABBA'), isEmpty);
    expect(await repo.watchCount().first, 4);
  });

  test('a shared track counts for each artist, with no combined entry', () async {
    await TrackWriteRepository(db).upsertBatch([
      t('/6', 'Duets', 'Andrea Bocelli, Giorgia', 'bocelli|duets'),
      t('/7', 'Solo', 'Andrea Bocelli', 'bocelli|solo'),
    ]);
    await db.customStatement("UPDATE tracks SET cover_key = 'duet' WHERE path = '/6'");
    final artists = await q.watchArtists().first;
    expect(artists.map((a) => a.key), ['a', 'abba', 'andrea bocelli', 'b', 'giorgia', 'queen']);
    ArtistSummary of(String key) => artists.firstWhere((a) => a.key == key);
    expect((of('andrea bocelli').trackCount, of('andrea bocelli').albumCount, of('andrea bocelli').coverKey), (2, 2, 'duet'));
    expect((of('giorgia').trackCount, of('giorgia').albumCount, of('giorgia').coverKey), (1, 1, 'duet'));
    expect((await q.watchArtistTracks('andrea bocelli').first).map((r) => r.path), ['/6', '/7']);
    expect((await q.watchArtistTracks('giorgia').first).map((r) => r.path), ['/6']);
    expect((await q.watchArtistAlbums('giorgia').first).single.albumKey, 'bocelli|duets');
    // An old combined key (history) still opens its tracks.
    expect((await q.watchArtistTracks('andrea bocelli, giorgia').first).map((r) => r.path), ['/6']);
    expect(await q.artistNamed('Andrea Bocelli, Giorgia'), isNull);
    expect((await q.artistNamed('Giorgia'))?.trackCount, 1);
    // «artist is» and the filter list say the same.
    final repo = TrackRepository(db);
    expect(await repo.countByRules(parseRules('artista:"Giorgia"').expr), 1);
    final giorgia = RuleIn(RuleField.artist, const ['Giorgia']);
    expect((await repo.watchByRules(giorgia).first).map((r) => r.path), ['/6']);
    expect((await repo.watchByRules(RuleNot(giorgia)).first), hasLength(6));
    final counts = await FilterCountsRepository(db).counts(FilterList.artists);
    expect(counts, contains(const ValueCount('Andrea Bocelli', 2)));
    expect(counts, contains(const ValueCount('Giorgia', 1)));
    expect(counts.map((c) => c.value), isNot(contains('Andrea Bocelli, Giorgia')));
  });

  test('the credits are split once until a credit changes, play counts included', () async {
    Future<List<String>> read() async {
      final artists = await q.artists();
      await q.watchArtistTracks('queen').first;
      await q.watchArtistAlbums('queen').first;
      await StatsQueries(db).period(StatsPeriod.month(2026, 10));
      return [for (final a in artists) a.key];
    }

    await read();
    final built = LibraryCredits.builds;
    // customUpdate, not customStatement: the watched queries must see the write.
    await db.customUpdate('UPDATE tracks SET play_count = play_count + 1', updates: {db.tracks});
    await read();
    expect(LibraryCredits.builds, built);
    await db.customUpdate("UPDATE tracks SET artist = 'Queen, Bowie' WHERE path = '/1'", updates: {db.tracks});
    expect(await read(), contains('bowie'));
    expect(LibraryCredits.builds, built + 1);
  });

  test('same album name, different artists -> two albums', () async {
    final albums = await q.watchAlbums().first;
    expect(albums.where((a) => a.title == 'Greatest Hits').length, 2);
  });

  test('compilation detected', () async {
    final albums = await q.watchAlbums().first;
    expect(albums.firstWhere((a) => a.title == 'Mix').variousArtists, true);
    expect(albums.firstWhere((a) => a.artist == 'Queen').trackCount, 2);
  });

  test('today: the album page lists only library rows (files and saved streams), never unsaved shadow rows', () async {
    final streamRows = StreamRowRepository(db);
    const key = 'queen|greatest hits';
    Future<void> stream(String id, {required bool saved}) async {
      final rowId = await db.into(db.tracks).insert(TracksCompanion.insert(
            path: 'stream:youtube:$id',
            title: 'S$id',
            albumKey: key,
            format: 'm4a',
            sizeBytes: 0,
            mtimeMs: 0,
            addedAt: 1,
            kind: const Value(2),
            album: const Value('Greatest Hits'),
            artist: const Value('Queen'),
          ));
      if (saved) await streamRows.setSaved('youtube:$id', true);
      expect(rowId, isPositive);
    }

    await stream('saved', saved: true);
    await stream('listened', saved: false);
    final tr = await q.watchAlbumTracks(key).first;
    expect(tr.map((e) => e.path), containsAll(['/1', '/2', 'stream:youtube:saved']));
    expect(tr.map((e) => e.path), isNot(contains('stream:youtube:listened')));
    expect(tr, hasLength(3));
  });

  test('artists and album tracks order', () async {
    final artists = await q.watchArtists().first;
    expect(artists.map((a) => a.key), ['a', 'abba', 'b', 'queen']);
    final tr = await q.watchAlbumTracks('queen|greatest hits').first;
    expect(tr.map((e) => e.path), ['/2', '/1']);
    final al = await q.watchArtistAlbums('queen').first;
    expect(al.single.albumKey, 'queen|greatest hits');
  });

  test('last played / added are the latest of the album\'s and artist\'s tracks',
      () async {
    await db.customStatement(
        "UPDATE tracks SET last_played_at = 500 WHERE path = '/1'");
    await db.customStatement(
        "UPDATE tracks SET last_played_at = 900, added_at = 77 WHERE path = '/2'");
    final albums = await q.watchAlbums().first;
    final queen = albums.firstWhere((a) => a.artist == 'Queen');
    expect(queen.lastPlayedAt, 900);
    expect(queen.addedAt, 77);
    expect(albums.firstWhere((a) => a.artist == 'ABBA').lastPlayedAt, isNull);
    final artists = await q.watchArtists().first;
    expect(artists.firstWhere((a) => a.key == 'queen').lastPlayedAt, 900);
  });

  test('artist cover is the most frequent cover among their tracks', () async {
    await db.customStatement(
        "UPDATE tracks SET cover_key = 'c1' WHERE path IN ('/1','/2')");
    await db.customStatement("UPDATE tracks SET cover_key = 'c2' WHERE path = '/3'");
    final artists = await q.watchArtists().first;
    expect(artists.firstWhere((a) => a.key == 'queen').coverKey, 'c1');
    expect(artists.firstWhere((a) => a.key == 'abba').coverKey, 'c2');
    expect(artists.firstWhere((a) => a.key == 'a').coverKey, isNull);
  });

  test('album with no hand-picked cover: the lowest cover_key, as before', () async {
    await db.customStatement("UPDATE tracks SET cover_key = 'b' WHERE path = '/1'");
    await db.customStatement("UPDATE tracks SET cover_key = 'a' WHERE path = '/2'");
    final albums = await q.watchAlbums().first;
    expect(albums.firstWhere((a) => a.artist == 'Queen').coverKey, 'a');
  });

  test('album cover picked by hand (cover_source 1) wins over automatic ones', () async {
    await db.customStatement("UPDATE tracks SET cover_key = 'a' WHERE path = '/1'");
    await db.customStatement(
        "UPDATE tracks SET cover_key = 'z', cover_source = 1 WHERE path = '/2'");
    final albums = await q.watchAlbums().first;
    expect(albums.firstWhere((a) => a.artist == 'Queen').coverKey, 'z');
  });

  test('a single track cover (cover_source 2) never becomes album or artist cover', () async {
    await db.customStatement(
        "UPDATE tracks SET cover_key = 'c1' WHERE path = '/1'");
    await db.customStatement(
        "UPDATE tracks SET cover_key = 'a', cover_source = 2 WHERE path = '/2'");
    final albums = await q.watchAlbums().first;
    expect(albums.firstWhere((a) => a.artist == 'Queen').coverKey, 'c1');
    final artists = await q.watchArtists().first;
    expect(artists.firstWhere((a) => a.key == 'queen').coverKey, 'c1');
  });

  test('album and artist with only single-track covers (cover_source 2) still get one', () async {
    await db.customStatement(
        "UPDATE tracks SET cover_key = 'a', cover_source = 2 WHERE path = '/1'");
    final albums = await q.watchAlbums().first;
    expect(albums.firstWhere((a) => a.artist == 'Queen').coverKey, 'a');
    final artists = await q.watchArtists().first;
    expect(artists.firstWhere((a) => a.key == 'queen').coverKey, 'a');
  });

  test('Jam suggestions: genre counts by lower(trim(genre)), random tracks visible only', () async {
    TracksCompanion g(String path, String? genre, {int kind = 0, bool missing = false}) =>
        TracksCompanion.insert(
          path: path,
          title: path,
          albumKey: 'k',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
          genre: Value(genre),
          kind: Value(kind),
          missing: Value(missing),
        );
    await db.batch((b) => b.insertAll(db.tracks, [
          g('/g1', 'Rock'),
          g('/g2', ' rock '),
          g('/g3', 'Édith'),
          g('/g4', null),
          g('/g5', 'Rock', kind: 2),
          g('/g6', 'Jazz', missing: true),
        ]));
    final ids = [
      for (final p in ['/g1', '/g2', '/g3', '/g4', '/g5', '/g6'])
        (await (db.select(db.tracks)..where((t) => t.path.equals(p))).getSingle()).id,
    ];
    // SQLite lower() is ASCII only: the accent stays, as in every other genre query.
    expect(await q.genreCounts(ids), {'rock': 2, 'Édith': 1});
    expect(await q.genreCounts(const []), isEmpty);
    expect((await q.randomTracks(genre: 'ROCK ')).map((e) => e.path).toSet(), {'/g1', '/g2'});
    expect((await q.randomTracks(limit: 3)).length, 3);
    expect((await q.randomTracks()).any((e) => e.path == '/g5' || e.path == '/g6'), false);
  });
}
