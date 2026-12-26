import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// Characterization of order and limit of the smart-playlist rules (phase 230.4):
// this is the «Playlist intelligenti» metric of docs/refactor/giro-dicembre/analisi.md,
// 0 id differences. Same library as rule_corpus_test.dart; each rule of its corpus
// returns these ids, in this order, for a given sort, seed and limit. «Almeno una» of
// the editor is the `OR` rules, «Tutte» the rules with terms side by side.

const _day = 86400000;

// id, title, artist, album, genre, year, seconds, format, folder, ageDays, plays, favourite
const _tracks = <(int, String, String?, String?, String?, int?, int, String, String, int, int, bool)>[
  (1, 'Bohemian Rhapsody', 'Queen', 'A Night at the Opera', 'Rock', 1975, 355, 'mp3', 'Rock', 10, 50, true),
  (2, 'Another One Bites the Dust', 'Queen', 'The Game', 'Rock', 1980, 215, 'flac', 'Rock', 400, 20, false),
  (3, 'No One Knows', 'Queens of the Stone Age', 'Songs for the Deaf', 'Rock', 2002, 253, 'mp3', 'Rock', 3, 0, false),
  (4, 'Go with the Flow', 'Queens of the Stone Age', 'Songs for the Deaf', 'Rock', 2002, 188, 'mp3', 'Rock', 3, 7, true),
  (5, 'One More Time', 'Daft Punk', 'Discovery', 'Electronic', 2001, 320, 'flac', 'Electro', 30, 12, false),
  (6, 'Around the World', 'Daft Punk', 'Homework', 'Electronic', 1997, 429, 'mp3', 'Electro', 800, 0, false),
  (7, 'Time', 'Pink Floyd', 'The Dark Side of the Moon', 'Rock', 1973, 413, 'flac', 'Rock', 200, 33, true),
  (8, 'Wish You Were Here', 'Pink Floyd', 'Wish You Were Here', 'Rock', 1975, 334, 'mp3', 'Rock', 90, 4, false),
  (9, 'Felicità', 'Al Bano', null, 'Pop', 1982, 225, 'mp3', 'Italia', 5, 0, false),
  (10, 'Piazza Grande', 'Lucio Dalla', 'Lucio Dalla', 'Pop', 1972, 240, 'mp3', 'Italia', 60, 9, false),
  (11, 'Caruso', 'Lucio Dalla', 'Caruso', 'Pop', 1986, 307, 'mp3', 'Italia', 14, 0, false),
  (12, "Round Midnight", 'Thelonious Monk', 'Misterioso', 'Jazz', 1948, 380, 'flac', 'Jazz', 500, 1, false),
  (13, 'So What', 'Miles Davis', 'Kind of Blue', 'Jazz', 1959, 562, 'flac', 'Jazz', 120, 15, true),
  (14, 'Untitled', null, null, null, null, 60, 'mp3', 'Rock', 1, 0, false),
  (15, 'Hurt', 'Johnny Cash', 'American IV', 'Country', 2002, 218, 'mp3', 'Country', 45, 6, false),
  // On the range bounds: 1970 and exactly 3:00 / 7 days / 20 plays; 1979 and exactly 4:00.
  (17, 'Edge One', 'Edge Band', 'Edges', 'Pop', 1970, 180, 'mp3', 'Edge', 7, 20, false),
  (18, 'Edge Two', 'Edge Band', 'Edges', 'Pop', 1979, 240, 'mp3', 'Edge', 6, 19, false),
];

const _rules = <String>[
  
  '',
  'time',
  '"one more"',
  'queen',
  'artista:Queen',
  'artista:"daft punk"',
  'album:wish',
  'genere:jazz',
  'cartella:Italia',
  'formato:flac',
  'preferiti',
  'mai-ascoltati',
  'anno:1975',
  'anno>2000',
  'anno>=2002',
  'anno<1960',
  'anno<=1973',
  'anno:1970..1979',
  'anno:1990..',
  'durata>6m',
  'durata:3m..4m',
  'aggiunto<7g',
  'ascolti>=20',
  'ascolti:0',
  '-genere:rock',
  'genere:jazz OR genere:country',
  'genere:rock artista:Queen',
  'preferiti formato:flac durata>5m',
];

void main() {
  late AppDatabase db;
  late TrackRepository repo;
  final now = DateTime(2026, 10, 16, 12);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db);
    for (final t in _tracks) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
            id: Value(t.$1),
            path: '/music/${t.$9}/${t.$1}.${t.$8}',
            title: t.$2,
            albumKey: '${t.$3}|${t.$4}',
            format: t.$8,
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: now.millisecondsSinceEpoch - t.$10 * _day - 1000,
            artist: Value(t.$3),
            album: Value(t.$4),
            genre: Value(t.$5),
            year: Value(t.$6),
            durationMs: Value(t.$7 * 1000),
            playCount: Value(t.$11),
            isFavorite: Value(t.$12),
          ));
    }
    // A missing track never shows, whatever the rule.
    await db.into(db.tracks).insert(TracksCompanion.insert(
        id: const Value(16), path: '/music/Rock/16.mp3', title: 'Gone', albumKey: 'k', format: 'mp3',
        sizeBytes: 1, mtimeMs: 1, addedAt: 1, artist: const Value('Queen'), missing: const Value(true)));
  });
  tearDown(() => db.close());

  Future<List<int>> run(String rules, {SortSpec sort = SortSpec.personal, int? limit, int? seed, bool mostPlayed = false}) async => [
        for (final t in await repo.watchByRules(parseRules(rules).expr,
            sort: sort, limit: limit, randomSeed: seed, mostPlayed: mostPlayed, now: now).first)
          t.id,
      ];

  test('default order of every rule of the corpus', () async {
    expect({for (final r in _rules) r: await run(r)}, _defaultOrder);
  });

  test('by title, with limit 3, of every rule of the corpus', () async {
    expect({for (final r in _rules) r: await run(r, sort: SortSpec.title, limit: 3)}, _titleLimit3);
  });

  test('every sort of the whole library and of an «Almeno una» rule', () async {
    final actual = <String, List<int>>{};
    const sorts = {
      'defaultOrder': SortSpec.personal,
      'title': SortSpec.title,
      'artist': SortSpec.artist,
      'album': SortSpec.album,
      'year': SortSpec.year,
      'addedAt': SortSpec.added,
      'duration': SortSpec.duration,
    };
    for (final MapEntry(key: name, value: s) in sorts.entries) {
      actual['all $name'] = await run('', sort: s);
      actual['any $name'] = await run('genere:jazz OR genere:country', sort: s);
    }
    expect(actual, _sorts);
  });

  test('seeded random order and limit', () async {
    final actual = <String, List<int>>{
      'seed 7': await run('', seed: 7),
      'seed 42': await run('', seed: 42),
      'seed 7 again': await run('', seed: 7),
      'seed 7 limit 5': await run('', seed: 7, limit: 5),
      'seed 7 rock': await run('genere:rock', seed: 7),
      'seed 7 any limit 2': await run('genere:jazz OR genere:country', seed: 7, limit: 2),
      'seed 7 title (seed wins)': await run('', seed: 7, sort: SortSpec.title, limit: 4),
    };
    expect(actual, _random);
  });

  test('most played, with and without limit', () async {
    final actual = <String, List<int>>{
      'all': await run('', mostPlayed: true),
      'limit 4': await run('', mostPlayed: true, limit: 4),
      'all (Tutte)': await run('genere:rock artista:Queen', mostPlayed: true),
    };
    expect(actual, _mostPlayed);
  });
}

const _defaultOrder = <String, List<int>>{
  '': [9, 5, 6, 17, 18, 15, 11, 10, 13, 7, 8, 4, 3, 1, 2, 12, 14],
  'time': [5, 7],
  '"one more"': [5],
  'queen': [4, 3, 1, 2],
  'artista:Queen': [4, 3, 1, 2],
  'artista:"daft punk"': [5, 6],
  'album:wish': [8],
  'genere:jazz': [13, 12],
  'cartella:Italia': [9, 11, 10],
  'formato:flac': [5, 13, 7, 2, 12],
  'preferiti': [13, 7, 4, 1],
  'mai-ascoltati': [9, 6, 11, 3, 14],
  'anno:1975': [8, 1],
  'anno>2000': [5, 15, 4, 3],
  'anno>=2002': [15, 4, 3],
  'anno<1960': [13, 12],
  'anno<=1973': [17, 10, 13, 7, 12],
  'anno:1970..1979': [17, 18, 10, 7, 8, 1],
  'anno:1990..': [5, 6, 15, 4, 3],
  'durata>6m': [6, 13, 7, 12],
  'durata:3m..4m': [9, 17, 18, 15, 10, 4, 2],
  'aggiunto<7g': [9, 18, 4, 3, 14],
  'ascolti>=20': [17, 7, 1, 2],
  'ascolti:0': [9, 6, 11, 3, 14],
  '-genere:rock': [9, 5, 6, 17, 18, 15, 11, 10, 13, 12, 14],
  'genere:jazz OR genere:country': [15, 13, 12],
  'genere:rock artista:Queen': [4, 3, 1, 2],
  'preferiti formato:flac durata>5m': [13, 7],
};
const _titleLimit3 = <String, List<int>>{
  '': [2, 6, 1],
  'time': [5, 7],
  '"one more"': [5],
  'queen': [2, 1, 4],
  'artista:Queen': [2, 1, 4],
  'artista:"daft punk"': [6, 5],
  'album:wish': [8],
  'genere:jazz': [12, 13],
  'cartella:Italia': [11, 9, 10],
  'formato:flac': [2, 5, 12],
  'preferiti': [1, 4, 13],
  'mai-ascoltati': [6, 11, 9],
  'anno:1975': [1, 8],
  'anno>2000': [4, 15, 3],
  'anno>=2002': [4, 15, 3],
  'anno<1960': [12, 13],
  'anno<=1973': [17, 10, 12],
  'anno:1970..1979': [1, 17, 18],
  'anno:1990..': [6, 4, 15],
  'durata>6m': [6, 12, 13],
  'durata:3m..4m': [2, 17, 18],
  'aggiunto<7g': [18, 9, 4],
  'ascolti>=20': [2, 1, 17],
  'ascolti:0': [6, 11, 9],
  '-genere:rock': [6, 11, 17],
  'genere:jazz OR genere:country': [15, 12, 13],
  'genere:rock artista:Queen': [2, 1, 4],
  'preferiti formato:flac durata>5m': [13, 7],
};
const _sorts = <String, List<int>>{
  'all defaultOrder': [9, 5, 6, 17, 18, 15, 11, 10, 13, 7, 8, 4, 3, 1, 2, 12, 14],
  'any defaultOrder': [15, 13, 12],
  'all title': [2, 6, 1, 11, 17, 18, 9, 4, 15, 3, 5, 10, 12, 13, 7, 14, 8],
  'any title': [15, 12, 13],
  'all artist': [14, 9, 6, 5, 17, 18, 15, 11, 10, 13, 7, 8, 2, 1, 4, 3, 12],
  'any artist': [15, 13, 12],
  'all album': [9, 14, 1, 15, 11, 5, 17, 18, 6, 13, 10, 12, 3, 4, 7, 2, 8],
  'any album': [15, 13, 12],
  'all year': [4, 15, 3, 5, 6, 11, 9, 2, 18, 1, 8, 7, 10, 17, 13, 12, 14],
  'any year': [15, 13, 12],
  'all addedAt': [14, 3, 4, 9, 18, 17, 1, 11, 5, 15, 10, 8, 13, 7, 2, 12, 6],
  'any addedAt': [15, 13, 12],
  'all duration': [13, 6, 7, 12, 1, 8, 5, 11, 3, 10, 18, 9, 15, 2, 4, 17, 14],
  'any duration': [13, 12, 15]
};
const _random = <String, List<int>>{
  'seed 7': [11, 5, 14, 10, 17, 3, 2, 7, 18, 8, 4, 1, 6, 15, 9, 12, 13],
  'seed 42': [3, 18, 10, 11, 6, 15, 5, 9, 12, 7, 14, 4, 1, 17, 2, 8, 13],
  'seed 7 again': [11, 5, 14, 10, 17, 3, 2, 7, 18, 8, 4, 1, 6, 15, 9, 12, 13],
  'seed 7 limit 5': [11, 5, 14, 10, 17],
  'seed 7 rock': [3, 2, 7, 8, 4, 1],
  'seed 7 any limit 2': [15, 12],
  'seed 7 title (seed wins)': [11, 5, 14, 10]
};
const _mostPlayed = <String, List<int>>{
  'all': [1, 7, 2, 17, 18, 13, 5, 10, 4, 15, 8, 12, 6, 11, 9, 3, 14],
  'limit 4': [1, 7, 2, 17],
  'all (Tutte)': [1, 2, 4, 3]
};
