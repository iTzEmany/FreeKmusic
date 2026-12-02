import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_health_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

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
);

void main() {
  late AppDatabase db;
  late LibraryHealthRepository repo;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LibraryHealthRepository(db);
  });
  tearDown(() => db.close());

  test('each category counts one and lists that track; hidden and non-music do not count (R-346, R-347)', () async {
    await db.batch(
      (b) => b.insertAll(db.tracks, [
        _t('ok'),
        _t('nocover', cover: false),
        _t('nolyrics', lyrics: null),
        _t('notags', artist: null),
        _t('noyear', year: null, album: 'A2'),
        _t('nogenre', genre: '', album: 'A3'),
        _t('gone', missing: true),
        _t('broken', duration: 0),
        _t('low', kbps: 96),
        _t('hiddenNoCover', cover: false, hidden: true),
        _t('episode', cover: false, kind: 1),
        _t('Dup', artist: 'X'),
        _t('dup', artist: 'X'),
      ]),
    );
    final c = (await repo.counts()).counts;
    expect(c[HealthCategory.noCover], 1);
    expect(c[HealthCategory.noLyrics], 1);
    expect(c[HealthCategory.missingTags], 3);
    expect(c[HealthCategory.missing], 1);
    expect(c[HealthCategory.broken], 1);
    expect(c[HealthCategory.lowQuality], 1);
    expect(c[HealthCategory.duplicates], 1);
    expect(c.containsKey(HealthCategory.unavailable), isFalse);
    for (final (cat, name) in [
      (HealthCategory.noCover, 'nocover'),
      (HealthCategory.noLyrics, 'nolyrics'),
      (HealthCategory.missing, 'gone'),
      (HealthCategory.broken, 'broken'),
      (HealthCategory.lowQuality, 'low'),
    ]) {
      expect((await repo.tracks(cat)).map((t) => t.title), [
        name,
      ], reason: '$cat');
    }
    expect(
      (await repo.duplicateGroups()).single.map((t) => t.title.toLowerCase()),
      ['dup', 'dup'],
    );
  });

  test('missing tags: artist, album, year and genre each count (R-347)', () async {
    await db.batch(
      (b) => b.insertAll(db.tracks, [
        _t('ok'),
        _t('a', artist: null),
        _t('b', album: null),
        _t('c', year: null),
        _t('d', genre: null),
      ]),
    );
    expect((await repo.tracks(HealthCategory.missingTags)).map((t) => t.title).toSet(), {'a', 'b', 'c', 'd'});
  });

  test('bitrate boundaries: 0 and 127/128 (R-353); lossless files never count as low quality', () async {
    await db.batch(
      (b) => b.insertAll(db.tracks, [
        _t('zero', kbps: 0),
        _t('b127', kbps: 127),
        _t('b128', kbps: 128),
        _t('flacLow', kbps: 90, format: 'flac'),
        _t('wavLow', kbps: 90, format: 'wav'),
      ]),
    );
    expect((await repo.tracks(HealthCategory.lowQuality)).map((t) => t.title), ['b127']);
  });

  test('a missing file only counts as missing, never in the other categories; summary adds the totals', () async {
    await db.batch(
      (b) => b.insertAll(db.tracks, [
        _t('gone', missing: true, cover: false, lyrics: null, artist: null, duration: 0, size: 0, kbps: 96),
        _t('fine'),
      ]),
    );
    final s = await repo.summary();
    expect(s.counts[HealthCategory.missing], 1);
    for (final c in HealthCategory.values.where((c) => c != HealthCategory.missing && s.counts.containsKey(c))) {
      expect(s.counts[c], 0, reason: '$c');
    }
    expect((s.library, s.withProblem, s.inOrder), (2, 1, 1));
  });

  test('96 kbps is low quality, 192 and no bitrate are not (R-353)', () async {
    await db.batch(
      (b) => b.insertAll(db.tracks, [
        _t('a', kbps: 96),
        _t('b', kbps: 192),
        _t('c', kbps: null),
      ]),
    );
    expect((await repo.counts()).counts[HealthCategory.lowQuality], 1);
  });

  test('counts on 10 000 tracks take under 2 s (R129)', () async {
    await db.batch(
      (b) => b.insertAll(db.tracks, [
        for (var i = 0; i < 10000; i++)
          _t(
            'song $i',
            cover: i % 3 != 0,
            lyrics: i % 2 == 0 ? null : 'x',
            artist: 'Artist ${i % 150}',
            kbps: i % 10 == 0 ? 96 : 192,
          ),
      ]),
    );
    await repo.counts(); // warm-up
    final sw = Stopwatch()..start();
    final c = await repo.counts();
    // ignore: avoid_print
    print(
      'library health counts on 10 000 tracks: ${sw.elapsedMilliseconds} ms',
    );
    expect(sw.elapsedMilliseconds, lessThan(2000));
    expect(c.counts[HealthCategory.lowQuality], 1000);
  });
}
