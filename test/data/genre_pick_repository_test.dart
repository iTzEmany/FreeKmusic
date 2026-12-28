import 'package:codecore/core/genres/genre_pick.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_genre_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:drift/drift.dart' show QueryExecutor, QueryInterceptor, Value, Variable, ApplyInterceptor, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

TracksCompanion _track(String path, {String? genre, String artist = 'Lazza', String album = 'Sirio'}) =>
    TracksCompanion.insert(
      path: path,
      title: path,
      albumKey: '${artist.toLowerCase()}|${album.toLowerCase()}',
      format: 'mp3',
      sizeBytes: 1,
      mtimeMs: 1,
      addedAt: 1,
      artist: Value(artist),
      album: Value(album),
      genre: Value(genre),
    );

class _Spy extends QueryInterceptor {
  _Spy(this.seen);
  final List<String> seen;

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor executor, String statement, List<Object?> args) {
    seen.add(statement);
    return super.runSelect(executor, statement, args);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late GenrePickRepository picks;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    picks = GenrePickRepository(db);
  });
  tearDown(() => db.close());

  Future<void> add(List<TracksCompanion> rows) => TrackWriteRepository(db).upsertBatch(rows);

  Future<int> idOf(String path) async =>
      (await db.customSelect("SELECT id FROM tracks WHERE path = '$path'").getSingle()).read<int>('id');

  Future<(String?, String?)> shown(String path) async {
    final p = await picks.pickOf(await idOf(path));
    return (p?.genre, p?.style);
  }

  test('computes what is missing, once, and again only what a write made stale', () async {
    await add([_track('/a', genre: 'Pop'), _track('/b', genre: 'Jazz', artist: 'Miles'), _track('/c')]);
    expect(await picks.refresh(block: 2), 3);
    expect([await shown('/a'), await shown('/b'), await shown('/c')], [('pop', null), ('jazz', null), (null, null)]);
    expect(await picks.refresh(), 0);
    // A play count is not a genre; the tag and the list of the tag are.
    await db.customStatement('UPDATE tracks SET play_count = 3, genre = genre');
    expect(await picks.refresh(), 0);
    await db.customStatement("UPDATE tracks SET genre = 'Rock' WHERE path = '/a'");
    expect(await picks.refresh(), 1);
    await TrackGenreRepository(db).replace(await idOf('/a'), ['Rock', 'Grunge']);
    expect(await picks.refresh(), 1);
    expect(await shown('/a'), ('rock', 'rock.grunge'));
  });

  test('a table change computes everything again; stopped, it carries on', () async {
    await add([for (var i = 0; i < 7; i++) _track('/$i', genre: 'Trap')]);
    var blocks = 0;
    expect(await picks.refresh(block: 3, cancelled: () => blocks++ > 0), 3);
    expect(await picks.refresh(block: 3), 4);
    await db.customStatement('UPDATE genre_picks SET table_version = -1');
    expect(await picks.refresh(), 7);
  });

  test('online labels: of the song, the album and the artist, also for a song that arrives later', () async {
    await add([_track('/a', genre: 'Pop'), _track('/v', genre: 'Pop', artist: 'Various Artists', album: 'Hits')]);
    await picks.refresh();
    await picks.saveLabels(GenrePickRepository.artistScope('Lazza'), GenreSource.musicbrainz, {'trap': 5, 'pop': 1});
    await picks.saveLabels(GenrePickRepository.artistScope('Various Artists'), GenreSource.musicbrainz, {'trap': 5});
    // Both are computed again; the compilation ignores its artist's labels.
    expect(await picks.refresh(), 2);
    expect(await shown('/a'), ('hiphop', 'hiphop.trap'));
    expect(await shown('/v'), ('pop', null));

    await add([_track('/new', genre: 'Pop', album: 'Locura')]);
    await picks.saveLabels(GenrePickRepository.albumScope('lazza|locura'), GenreSource.discogs, {'Italian rap': 1});
    await picks.refresh();
    expect(await shown('/new'), ('hiphop', 'hiphop.italian_rap'));

    await picks.saveLabels(GenrePickRepository.trackScope(await idOf('/a')), GenreSource.musicbrainz, {'drill': 1});
    await picks.refresh();
    expect(await shown('/a'), ('hiphop', 'hiphop.drill'));
    await db.customStatement("DELETE FROM tracks WHERE path = '/a'");
    expect(
      await db.customSelect("SELECT scope_key FROM genre_labels WHERE scope_key LIKE 't:%'").get(),
      isEmpty,
    );
  });

  test('a choice by hand stays through writes, labels and table changes, until given back', () async {
    await add([_track('/a', genre: 'Pop')]);
    final id = await idOf('/a');
    await picks.setManual([id], 'rock', 'rock.grunge');
    await db.customStatement("UPDATE tracks SET genre = 'Jazz'");
    await picks.saveLabels(GenrePickRepository.trackScope(id), GenreSource.musicbrainz, {'trap': 1});
    await db.customStatement('UPDATE genre_picks SET table_version = -1');
    await picks.refresh();
    expect(await picks.pickOf(id), (genre: 'rock', style: 'rock.grunge', byHand: true));
    await picks.clearManual([id]);
    expect(await picks.pickOf(id), (genre: 'hiphop', style: 'hiphop.trap', byHand: false));
  });

  test('rename and merge, for the songs still to come too, without loops, with undo', () async {
    await add([_track('/s', genre: 'Soundtrack'), _track('/c', genre: 'Classical', artist: 'Bach')]);
    await picks.refresh();
    await picks.rename('classical', ' Orchestra ');
    expect(await picks.merge('soundtrack', 'classical'), isTrue);
    expect(await picks.merge('classical', 'soundtrack'), isFalse);
    expect(await shown('/s'), ('classical', null));
    await add([_track('/later', genre: 'Colonna sonora')]);
    await picks.refresh();
    expect(await shown('/later'), ('classical', null));
    expect((await picks.watchRules().first)['classical']?.name, 'Orchestra');

    await picks.unmerge('soundtrack');
    await picks.rename('classical', null);
    expect([await shown('/s'), await shown('/later')], [('soundtrack', null), ('soundtrack', null)]);
    expect(await picks.watchRules().first, isEmpty);
  });

  test('a merge is undone and a name given back on a rule that has both', () async {
    await add([_track('/s', genre: 'Soundtrack')]);
    await picks.refresh();
    await picks.rename('soundtrack', 'OST');
    await picks.merge('soundtrack', 'classical');
    await picks.unmerge('soundtrack');
    expect(await shown('/s'), ('soundtrack', null));
    await picks.merge('soundtrack', 'classical');
    await picks.rename('soundtrack', null);
    final rule = (await picks.watchRules().first)['soundtrack'];
    expect((rule?.name, rule?.mergedInto), (null, 'classical'));
  });

  test('a saved stream merged into the kept file keeps the choice made by hand', () async {
    await add([
      _track('stream:abc', genre: 'Pop').copyWith(kind: const Value(2), saved: const Value(true)),
      _track('/file', genre: 'Pop'),
    ]);
    await picks.refresh();
    await picks.setManual([await idOf('stream:abc')], 'rock', 'rock.grunge');
    await StreamRowRepository(db).mergeStreamRow('abc', await idOf('/file'));
    expect(await picks.pickOf(await idOf('/file')), (genre: 'rock', style: 'rock.grunge', byHand: true));
  });

  test('the labels of a compilation album are not those of its songs', () async {
    await add([
      _track('/va', genre: 'Pop', album: 'Hits').copyWith(albumArtist: const Value('VV.AA.'), albumKey: const Value('vv.aa.|hits')),
      _track('/own', genre: 'Pop', album: 'Sirio').copyWith(albumArtist: const Value('Lazza')),
      _track('/unknown', genre: 'Pop', artist: 'Unknown artist'),
    ]);
    await picks.saveLabels(GenrePickRepository.albumScope('vv.aa.|hits'), GenreSource.discogs, {'House': 1});
    await picks.saveLabels(GenrePickRepository.albumScope('lazza|sirio'), GenreSource.discogs, {'Trap': 1});
    await picks.saveLabels(GenrePickRepository.artistScope('Unknown artist'), GenreSource.musicbrainz, {'jazz': 1});
    await picks.refresh();
    expect([await shown('/va'), await shown('/own'), await shown('/unknown')],
        [('pop', null), ('hiphop', 'hiphop.trap'), ('pop', null)]);
  });

  test('looking for stale songs does not walk the table of songs', () async {
    final seen = <String>[];
    final spied = AppDatabase(NativeDatabase.memory().interceptWith(_Spy(seen)));
    addTearDown(spied.close);
    await TrackWriteRepository(spied).upsertBatch([_track('/a', genre: 'Jazz')]);
    seen.clear();
    await GenrePickRepository(spied).refresh();
    final sql = seen.firstWhere((s) => s.contains('genre_picks'));
    final plan = await spied
        .customSelect('EXPLAIN QUERY PLAN $sql', variables: [for (var i = 0; i < 3; i++) const Variable<int>(1)])
        .get();
    final steps = [for (final r in plan) r.read<String>('detail')];
    expect(steps.where((s) => s.contains('tracks_kind')), isNotEmpty, reason: '$steps');
    expect(steps.where((s) => s.contains('genre_picks_version')), isNotEmpty, reason: '$steps');
  });

  test('labels of an unknown source (a newer app) are skipped, not fatal', () async {
    await add([_track('/a', genre: 'Jazz')]);
    await db.customStatement("INSERT INTO genre_labels VALUES ('ar:lazza', 99, 'trap', 1)");
    expect(await picks.refresh(), 1);
    expect(await shown('/a'), ('jazz', null));
  });

  test('the list and the page: counts, styles, «Altro», without genre', () async {
    await add([
      for (var i = 0; i < 3; i++) _track('/t$i', genre: 'Trap'),
      _track('/d', genre: 'Drill'),
      _track('/h', genre: 'Hip-Hop'),
      _track('/j', genre: 'Jazz'),
      _track('/n'),
      _track('/gone', genre: 'Trap'),
    ]);
    await db.customStatement("UPDATE tracks SET missing = 1 WHERE path = '/gone'");
    // Not computed yet: still in the list, without genre.
    await picks.refresh();
    await add([_track('/fresh', genre: 'Metal')]);
    final list = await picks.watchGenres().first;
    expect([for (final g in list) (g.id, g.count)], [('hiphop', 5), ('jazz', 1), (null, 2)]);
    expect(list.first.styles, [(id: 'hiphop.trap', count: 3), (id: 'hiphop.drill', count: 1)]);

    Future<List<String>> paths(String? g, {String? style, List<String>? notStyles}) async =>
        [for (final t in await picks.watchSongs(g, style: style, notStyles: notStyles).first) t.path]..sort();
    expect(await paths('hiphop'), ['/d', '/h', '/t0', '/t1', '/t2']);
    expect(await paths('hiphop', style: 'hiphop.drill'), ['/d']);
    expect(await paths('hiphop', notStyles: ['hiphop.trap']), ['/d', '/h']);
    expect(await paths(null), ['/fresh', '/n']);
  });

  test('3000 songs are computed in blocks of 200', () async {
    const genres = ['Pop', 'Hip-Hop/Rap', 'Trap', 'Rock', null];
    await add([for (var i = 0; i < 3000; i++) _track('/$i', genre: genres[i % 5])]);
    var blocks = 0;
    expect(await picks.refresh(cancelled: () => ++blocks < 0), 3000);
    expect(blocks, 16);
  });
}
