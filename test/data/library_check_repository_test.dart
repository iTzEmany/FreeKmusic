import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/duplicate_repository.dart';
import 'package:codecore/data/repositories/library_check_repository.dart';
import 'package:codecore/data/repositories/review_queries.dart';
import 'package:codecore/data/repositories/track_marks_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/library/duplicate_finder.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

TracksCompanion _t(
  String name, {
  bool cover = true,
  String? lyrics = 'la',
  String? artist = 'Band',
  String? album = 'Alb',
  bool missing = false,
  bool hidden = false,
  int duration = 200000,
  int size = 1000,
  int? kbps = 192,
  int kind = 0,
  int? year = 2000,
  String? genre = 'Rock',
  String format = 'mp3',
  int enrich = 0,
  String? sha,
}) => TracksCompanion.insert(
  path: '/m/$name.mp3',
  title: name,
  albumKey: 'k',
  format: format,
  sizeBytes: size,
  mtimeMs: 1,
  addedAt: 1,
  artist: Value(artist),
  year: Value(year),
  genre: Value(genre),
  album: Value(album),
  hasCover: Value(cover),
  lyricsPlain: Value(lyrics),
  missing: Value(missing),
  ignored: Value(hidden),
  durationMs: Value(duration),
  bitrateKbps: Value(kbps),
  kind: Value(kind),
  enrichStatus: Value(enrich),
  sha256: Value(sha),
);

/// A mixed library: every problem once, plus rows that must never count (hidden, episode, shadow).
List<TracksCompanion> _seed() => [
  _t('ok'),
  _t('nocover', cover: false),
  _t('nolyrics', lyrics: null),
  _t('notags', artist: null),
  _t('noyear', year: null, album: 'A2'),
  _t('gone', missing: true, cover: false),
  _t('broken', duration: 0),
  _t('low', kbps: 96),
  _t('nothing', enrich: 2, cover: false),
  _t('nothing2', enrich: 2),
  _t('hiddenNoCover', cover: false, hidden: true),
  _t('episode', cover: false, kind: 1, enrich: 2),
  _t('shadow', cover: false, kind: 2, enrich: 2, lyrics: null),
  _t('shadowGone', kind: 2, missing: true),
  _t('Dup', artist: 'X'),
  _t('dup', artist: 'X'),
];

List<String> _titles(List<Track> rows) =>
    [for (final t in rows) t.title]..sort();

void main() {
  late AppDatabase db;
  late SettingsStore store;
  late LibraryCheckRepository repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = SettingsStore(await SharedPreferences.getInstance());
    db = AppDatabase(NativeDatabase.memory());
    repo = LibraryCheckRepository(db, store);
  });
  tearDown(() => db.close());

  Future<void> seed() => db.batch((b) => b.insertAll(db.tracks, _seed()));

  test('empty database: every section is empty and counts 0', () async {
    for (final s in LibraryCheckSection.values) {
      expect(await repo.rows(s), isEmpty, reason: '$s');
    }
    expect(await repo.duplicates(), isEmpty);
    final c = await repo.counts();
    expect(c.values.every((n) => n == 0), isTrue);
    expect(c.containsKey(LibraryCheckSection.unavailable), isFalse);
  });

  test('each section holds exactly its rows (hidden, episode and shadow rows never count); counts match the rows', () async {
    await seed();
    const expected = {
      LibraryCheckSection.noCover: ['nocover', 'nothing'],
      LibraryCheckSection.noLyrics: ['nolyrics'],
      LibraryCheckSection.missingTags: ['notags', 'noyear'],
      LibraryCheckSection.broken: ['broken'],
      LibraryCheckSection.lowQuality: ['low'],
    };
    final c = await repo.counts();
    for (final e in expected.entries) {
      final rows = await repo.rows(e.key);
      expect(_titles(rows), e.value, reason: '${e.key}');
      expect(c[e.key], rows.length, reason: '${e.key}');
    }
  });

  test('summary: 100 files, 10 missing, 5 without cover are 85 in order; hidden and episodes stay out', () async {
    await db.batch(
      (b) => b.insertAll(db.tracks, [
        for (var i = 0; i < 85; i++) _t('ok$i'),
        for (var i = 0; i < 10; i++) _t('gone$i', missing: true),
        for (var i = 0; i < 5; i++) _t('nc$i', cover: false),
        _t('hidden', cover: false, hidden: true),
        _t('episode', cover: false, kind: 1),
      ]),
    );
    final s = await repo.summary();
    expect((s.total, s.withProblem), (100, 15));
    // a track in two sections counts once
    await db.batch(
      (b) => b.insert(db.tracks, _t('both', cover: false, kbps: 64)),
    );
    expect((await repo.summary()).withProblem, 16);
  });

  test(
    'nothingFound: same rows as the old review finder; dismissed stay out',
    () async {
      await seed();
      List<String> oldNothing(List<Track> all) => [
        for (final t in all)
          if (reviewReasons(t).contains(ReviewReason.nothingFound)) t.title,
      ]..sort();
      final old = oldNothing(await ReviewQueries(db).watch().first);
      expect(old, ['nothing', 'nothing2']);
      final rows = await repo.rows(LibraryCheckSection.nothingFound);
      expect(_titles(rows), old);
      final id = rows.first.id;
      await TrackMarksRepository(db).setMark(id, TrackMark.reviewDismissed, true);
      final left = await repo.rows(LibraryCheckSection.nothingFound);
      expect(left.map((t) => t.id), isNot(contains(id)));
      expect(
        (await repo.counts())[LibraryCheckSection.nothingFound],
        left.length,
      );
      expect(
        _titles(left),
        oldNothing(await ReviewQueries(db).watch(dismissed: {id}).first),
      );
    },
  );

  test('missing: same rows as watchMissing; the detached predicate takes rows out of it', () async {
    await seed();
    final old = _titles(await TrackRepository(db).watchMissing().first);
    expect(old, ['gone']);
    expect(_titles(await repo.rows(LibraryCheckSection.missing)), old);
    final detached = LibraryCheckRepository(
      db,
      store,
      detachedSql: "path LIKE '/m/gone%'",
    );
    expect(await detached.rows(LibraryCheckSection.missing), isEmpty);
    expect((await detached.counts())[LibraryCheckSection.missing], 0);
  });

  test('duplicates: same groups as the old finders; a group marked «Non sono duplicati» never comes back', () async {
    await seed();
    final old = findDuplicates(await DuplicateRepository(db).entries())
        .map((g) => g.key)
        .toList();
    expect(old, hasLength(1));
    final groups = await repo.duplicates();
    expect(groups.map((g) => g.key), old);
    expect((await repo.counts())[LibraryCheckSection.duplicates], 1);

    await repo.markNotDuplicates(groups.single);
    expect(store.readNotDuplicates(), {groups.single.key}, reason: 'the double write keeps 1.9.0 whole');
    expect(await repo.duplicates(), isEmpty);
    expect((await repo.counts())[LibraryCheckSection.duplicates], 0);
    // a fresh repository over the same prefs still hides it
    expect(await LibraryCheckRepository(db, store).duplicates(), isEmpty);
  });

  test('duplicates use the stored fingerprints: the same hash joins different names', () async {
    await db.batch(
      (b) => b.insertAll(db.tracks, [
        _t('a', artist: 'P', size: 5, sha: 'h'),
        _t('zzz', artist: 'Q', size: 5, sha: 'h'),
      ]),
    );
    expect((await repo.duplicates()).single.exact, isTrue);
  });
}
