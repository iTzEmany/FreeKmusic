import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/artist_info_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// 236.5: the preview of a smart playlist is the first rows of the playlist itself, and
// tells which cards of an «Almeno una» rule each row satisfies.

// id, title, artist, genre, year, plays
const _tracks = <(int, String, String, String, int, int)>[
  (1, 'Bohemian Rhapsody', 'Queen', 'Rock', 1975, 50),
  (2, 'Another One', 'Queen', 'Rock', 1980, 20),
  (3, 'No One Knows', 'Queens of the Stone Age', 'Rock', 2002, 0),
  (4, 'One More Time', 'Daft Punk', 'Electronic', 2001, 12),
  (5, 'Round Midnight', 'Thelonious Monk', 'Jazz', 1948, 1),
  (6, 'So What', 'Miles Davis', 'Jazz', 1959, 15),
  (7, 'Hurt', 'Johnny Cash', 'Country', 2002, 6),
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
            path: '/music/${t.$1}.mp3',
            title: t.$2,
            albumKey: t.$3,
            format: 'mp3',
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: now.millisecondsSinceEpoch - 1000,
            artist: Value(t.$3),
            genre: Value(t.$4),
            year: Value(t.$5),
            playCount: Value(t.$6),
          ));
    }
    // Tags, favourites and countries, so the rules above reach their tables.
    final tag = await db.into(db.userTags).insert(UserTagsCompanion.insert(name: 'chill'));
    for (final id in [1, 5]) {
      await db.into(db.trackTags).insert(TrackTagsCompanion.insert(trackId: id, tagId: tag));
    }
    await (db.update(db.tracks)..where((t) => t.id.equals(2))).write(const TracksCompanion(isFavorite: Value(true)));
    await db.into(db.artistCountries).insert(
        ArtistCountriesCompanion.insert(artistKey: ArtistInfoRepository.keyOf('Thelonious Monk'), country: const Value('IT'), checkedAt: 1));
  });
  tearDown(() => db.close());

  Future<List<int>> real(String rules, SortOption sort, int limit, {int? seed, bool mp = false}) async => [
        for (final t in await repo
            .watchByRules(parseRules(rules).expr, sort: sort, limit: limit, randomSeed: seed, mostPlayed: mp, now: now)
            .first)
          t.id,
      ];

  Future<List<int>> preview(String rules, SortOption sort, int limit, {int? seed, bool mp = false}) async => [
        for (final r in await repo.previewByRules(parseRules(rules).expr,
            sort: sort, limit: limit, randomSeed: seed, mostPlayed: mp, now: now))
          r.track.id,
      ];

  test('same ids and order as the playlist, for several rules, sorts and limits', () async {
    for (final rules in ['', 'queen', 'genere:rock -anno<1980', 'genere:jazz OR anno>2000', 'tag:chill', 'preferiti', 'nazionalita:IT', 'solo-streaming', 'mai-ascoltati OR nazionalita:IT']) {
      for (final sort in SortOption.values) {
        for (final limit in [2, 30]) {
          expect(await preview(rules, sort, limit), await real(rules, sort, limit), reason: '$rules $sort $limit');
        }
      }
      expect(await preview(rules, SortOption.title, 3, seed: 7), await real(rules, SortOption.title, 3, seed: 7));
      expect(await preview(rules, SortOption.title, 3, mp: true), await real(rules, SortOption.title, 3, mp: true));
    }
  });

  test('the default limit is 30', () async {
    for (var i = 100; i < 140; i++) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          id: Value(i), path: '/m/$i.mp3', title: 't$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    }
    expect((await repo.previewByRules(parseRules('').expr)).length, 30);
  });

  test('no cards: no flags', () async {
    final rows = await repo.previewByRules(parseRules('genere:jazz OR genere:rock').expr, now: now);
    expect(rows, isNotEmpty);
    expect(rows.every((r) => r.cards.isEmpty), isTrue);
  });

  test('cards of mixed types: the flags follow the order of the cards and their variables', () async {
    // number, text, list-ish and a negated card: each one binds its own variables.
    const cardRules = ['anno>2000', 'artista:Queen', 'genere:jazz', '-genere:rock'];
    final cards = [for (final c in cardRules) parseRules(c).expr];
    final rows = await repo.previewByRules(parseRules(cardRules.join(' OR ')).expr,
        sort: SortOption.title, cards: cards, now: now);
    final byCard = [for (final c in cardRules) (await real(c, SortOption.defaultOrder, 30)).toSet()];
    expect(rows.map((r) => r.track.id).toSet(), byCard.expand((e) => e).toSet());
    for (final r in rows) {
      expect(r.cards, [for (var i = 0; i < cards.length; i++) if (byCard[i].contains(r.track.id)) i],
          reason: r.track.title);
    }
    // And it still sorts like the playlist.
    expect(rows.map((r) => r.track.id).toList(), await real(cardRules.join(' OR '), SortOption.title, 30));
  });
}
