// Characterization (fase 230.2): the full output of the stats queries today,
// on a fixed library and fixed dates (no real clock). Green on current code.
// Pinned for the refactor «giro-dicembre»: F-1506 (stats outputs), F-1507
// (watchPeriod re-emits only on `plays`, flipped in fase 232).
import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/home_sections.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/repositories/stats_queries.dart';
import 'package:drift/drift.dart' show TableUpdateQuery, Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

int _ms(int y, int m, int d, [int h = 12, int min = 0]) =>
    DateTime(y, m, d, h, min).millisecondsSinceEpoch;

void main() {
  late AppDatabase db;
  late PlayHistoryRepository history;
  late StatsQueries stats;
  late Map<String, int> id;

  Future<int> track(
    String title, {
    String? artist,
    String? album,
    String? albumKey,
    int playCount = 0,
    int? lastPlayed,
  }) async {
    await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/$title.mp3', title: title, albumKey: albumKey ?? 'none',
          format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
          artist: Value(artist), album: Value(album),
          playCount: Value(playCount), lastPlayedAt: Value(lastPlayed)));
    return (await (db.select(db.tracks)..where((t) => t.path.equals('/$title.mp3'))).getSingle()).id;
  }

  Future<void> setExcluded(String title, bool v) =>
      (db.update(db.tracks)..where((t) => t.id.equals(id[title]!)))
          .write(TracksCompanion(excludeFromStats: Value(v)));

  Future<void> listen(String title, int at, int ms) =>
      history.start(id[title]!, at, msPlayed: ms);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    history = PlayHistoryRepository(db);
    stats = StatsQueries(db);
    id = {
      'Alpha': await track('Alpha', artist: 'Aria', album: 'First', albumKey: 'aria|first', playCount: 5, lastPlayed: _ms(2026, 9, 10)),
      'Beta': await track('Beta', artist: 'Aria', album: 'First', albumKey: 'aria|first', playCount: 4, lastPlayed: _ms(2026, 9, 20)),
      'Gamma': await track('Gamma', artist: 'Bruno', album: 'Second', albumKey: 'bruno|second', playCount: 3, lastPlayed: _ms(2026, 10, 25)),
      'Delta': await track('Delta', artist: 'Bruno', album: 'Second', albumKey: 'bruno|second', playCount: 1, lastPlayed: _ms(2026, 10, 3)),
      'Echo': await track('Echo', artist: 'Carla', playCount: 2, lastPlayed: _ms(2026, 10, 12)),
      'Foxtrot': await track('Foxtrot', artist: 'aria '),
    };
    // September.
    await listen('Alpha', _ms(2026, 9, 10, 11), 70000);
    await listen('Beta', _ms(2026, 9, 20, 10), 80000);
    // October.
    await listen('Gamma', _ms(2026, 10, 3, 9), 300000);
    await listen('Alpha', _ms(2026, 10, 3, 21, 45), 200000);
    await listen('Alpha', _ms(2026, 10, 10, 21, 45), 100000);
    await listen('Echo', _ms(2026, 10, 12, 14), 60000);
    await listen('Foxtrot', _ms(2026, 10, 12, 22), 40000);
    await listen('Gamma', _ms(2026, 10, 24, 21, 45), 50000);
  });
  tearDown(() => db.close());

  test('October snapshot: totals and rankings', () async {
    final s = await stats.period(StatsPeriod.month(2026, 10));
    expect((s.plays, s.playedMs, s.distinctTracks, s.isEmpty), (6, 750000, 4, false));
    // Listens, then time, then id: Gamma and Alpha tie on 2 listens.
    expect([for (final t in s.topTracks) (t.name, t.plays, t.playedMs, t.artist)], [
      ('Gamma', 2, 350000, 'Bruno'),
      ('Alpha', 2, 300000, 'Aria'),
      ('Echo', 1, 60000, 'Carla'),
      ('Foxtrot', 1, 40000, 'aria '),
    ]);
    // 'Aria' and 'aria ' are one artist; the smaller spelling is shown.
    expect([for (final a in s.topArtists) (a.key, a.name, a.plays, a.playedMs)], [
      ('aria', 'Aria', 3, 340000),
      ('bruno', 'Bruno', 2, 350000),
      ('carla', 'Carla', 1, 60000),
    ]);
    // Foxtrot has no album: left out.
    expect([for (final a in s.topAlbums) (a.key, a.name, a.artist, a.plays, a.playedMs)], [
      ('bruno|second', 'Second', 'Bruno', 2, 350000),
      ('aria|first', 'First', 'Aria', 2, 300000),
    ]);
  });

  test('October snapshot: bars, favourite hour, first listen', () async {
    final s = await stats.period(StatsPeriod.month(2026, 10));
    expect(s.msPerBucket, hasLength(31));
    expect({
      for (var i = 0; i < 31; i++)
        if (s.msPerBucket[i] != 0) i + 1: s.msPerBucket[i],
    }, {3: 500000, 10: 100000, 12: 100000, 24: 50000});
    // The 21:45 listens: SQL buckets by UTC hour, so only :45 survives a +5:45 zone.
    expect(s.favouriteHour, 21);
    expect(s.firstTitle, 'Gamma');
    expect(s.firstAt, DateTime(2026, 10, 3, 9));
  });

  test('year snapshot: one bar per month', () async {
    final s = await stats.period(StatsPeriod.year(2026));
    expect((s.plays, s.playedMs, s.distinctTracks), (8, 900000, 5));
    expect(s.msPerBucket, [0, 0, 0, 0, 0, 0, 0, 0, 150000, 750000, 0, 0]);
    expect(s.firstTitle, 'Alpha');
    expect(s.firstAt, DateTime(2026, 9, 10, 11));
    expect(s.topTracks.first.name, 'Alpha');
    expect((s.topTracks.first.plays, s.topTracks.first.playedMs), (3, 370000));
  });

  test('topArtistsSince: by time played, main artist', () async {
    final top = await stats.topArtistsSince(DateTime(2026, 9, 1));
    expect([for (final a in top) (a.key, a.name, a.plays, a.playedMs)], [
      ('aria', 'Aria', 5, 490000),
      ('bruno', 'Bruno', 2, 350000),
      ('carla', 'Carla', 1, 60000),
    ]);
    final oct = await stats.topArtistsSince(DateTime(2026, 10, 1), limit: 2);
    expect([for (final a in oct) (a.key, a.plays, a.playedMs)], [
      ('bruno', 2, 350000),
      ('aria', 3, 340000),
    ]);
  });

  test('top tracks by play_count', () async {
    final top = await LibraryQueries(db).watchTopTracks(limit: 4).first;
    expect([for (final t in top) t.title], ['Alpha', 'Beta', 'Gamma', 'Echo']);
  });

  test('albums to rediscover: played 3+ times, idle for 60 days', () async {
    final albums = await LibraryQueries(db).watchAlbums().first;
    expect([for (final a in albums) (a.albumKey, a.playCount)], [
      ('none', 2), // no album title: sorts first
      ('aria|first', 9),
      ('bruno|second', 4),
    ]);
    // Cutoff 21 Oct: only «First» (last played 20 Sep) is idle enough.
    expect([for (final a in rediscoverAlbums(albums, DateTime(2026, 12, 20))) a.albumKey], ['aria|first']);
    // Cutoff 11 Nov: «Second» (last played 25 Oct) too, fewer plays after.
    expect([for (final a in rediscoverAlbums(albums, DateTime(2027, 1, 10))) a.albumKey], ['aria|first', 'bruno|second']);
  });

  test('watchPeriod re-emits when a track flag changes (F-1507)', () async {
    final got = <PeriodStats>[];
    final waiters = <Completer<void>>[];
    final sub = stats.watchPeriod(StatsPeriod.month(2026, 10)).listen((s) {
      got.add(s);
      for (final w in waiters.toList()) {
        if (!w.isCompleted) w.complete();
      }
    });
    // The generator's cancel waits on drift's update stream, which db.close ends: do not await it.
    addTearDown(() => unawaited(sub.cancel()));
    Future<void> next() {
      final c = Completer<void>();
      waiters.add(c);
      return c.future;
    }

    await next();
    expect(got.single.plays, 6);
    // Let the stream start listening to table updates.
    await db.customSelect('SELECT 1').get();
    await db.customSelect('SELECT 1').get();

    final second = next();
    await setExcluded('Echo', true);
    await second;
    expect(got, hasLength(2));
    expect((got.last.plays, got.last.playedMs), (5, 690000));
    expect(got.last.topTracks.map((t) => t.name), isNot(contains('Echo')));
  });

  test('watchPlaysIn re-emits when the flag changes', () async {
    final got = <int>[];
    final sub = stats.watchPlaysIn(StatsPeriod.month(2026, 10)).listen(got.add);
    addTearDown(() => unawaited(sub.cancel()));
    while (got.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(got, [6]);
    await setExcluded('Echo', true);
    while (got.length < 2) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(got, [6, 5]);
  });

  test('a burst of track writes collapses into at most one more recompute', () async {
    final got = <PeriodStats>[];
    final sub = stats.watchPeriod(StatsPeriod.month(2026, 10)).listen(got.add);
    addTearDown(() => unawaited(sub.cancel()));
    while (got.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    await Future.wait([
      for (var i = 0; i < 20; i++)
        (db.update(db.tracks)..where((t) => t.id.equals(id['Echo']!)))
            .write(TracksCompanion(title: Value('E$i'))),
    ]);
    // Until the last write shows (bounded: a missing update fails the expectation below, not a hang).
    for (var i = 0; i < 5000 && !got.last.topTracks.any((t) => t.name == 'E19'); i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(got.length, lessThanOrEqualTo(3));
    expect(got.last.topTracks.map((t) => t.name), contains('E19'));
  });

  test('a failed recompute still lets an update that arrived during it trigger one more', () async {
    final started = Completer<void>(), release = Completer<void>();
    var calls = 0;
    final values = <int>[], errors = <Object>[];
    final done = Completer<void>();
    final sub = stats.watchRecomputed<int>(() async {
      final n = ++calls;
      if (n == 1) {
        started.complete();
        await release.future;
        throw StateError('transient');
      }
      return n;
    }).listen((v) {
      values.add(v);
      done.complete();
    }, onError: errors.add);
    addTearDown(() => unawaited(sub.cancel()));
    await started.future;
    // A write lands while the first run is still going; the probe listens after the watcher, so it sees it second.
    final seen = db.tableUpdates(TableUpdateQuery.onAllTables([db.tracks])).first;
    await (db.update(db.tracks)..where((t) => t.id.equals(id['Echo']!))).write(const TracksCompanion(title: Value('X')));
    await seen;
    release.complete();
    await done.future.timeout(const Duration(seconds: 20));
    expect([calls, errors.length], [2, 1]);
    expect(values, [2]);
  });

  test('library sums and favourite hour skip the excluded', () async {
    await setExcluded('Alpha', true);
    final lib = LibraryQueries(db);
    final album = (await lib.watchAlbums().first).firstWhere((a) => a.title == 'First');
    expect(album.playCount, 4); // Beta only; Alpha's 5 left out
    expect(album.trackCount, 2); // still in the library
    final artist = (await lib.watchArtists().first).firstWhere((a) => a.name == 'Aria');
    expect(artist.playCount, 4);
    // Both 21:45 listens were Alpha's: the favourite hour of October moves.
    final s = await stats.period(StatsPeriod.month(2026, 10));
    expect(s.favouriteHour, isNot(21));
  });

  group('excluded from stats (D-1047)', () {
    test('nothing excluded: October as before, Gamma out changes only Gamma', () async {
      await setExcluded('Gamma', true);
      final s = await stats.period(StatsPeriod.month(2026, 10));
      expect((s.plays, s.playedMs, s.distinctTracks), (4, 400000, 3));
      expect([for (final t in s.topTracks) t.name], ['Alpha', 'Echo', 'Foxtrot']);
      expect([for (final a in s.topArtists) (a.key, a.plays)], [('aria', 3), ('carla', 1)]);
      expect([for (final a in s.topAlbums) a.key], ['aria|first']);
      expect({
        for (var i = 0; i < 31; i++)
          if (s.msPerBucket[i] != 0) i + 1: s.msPerBucket[i],
      }, {3: 200000, 10: 100000, 12: 100000});
      expect(s.firstTitle, 'Alpha');
      expect(await stats.playsIn(StatsPeriod.month(2026, 10)), 4);
      // September is untouched.
      expect((await stats.period(StatsPeriod.month(2026, 9))).plays, 2);
      final top = await stats.topArtistsSince(DateTime(2026, 9, 1));
      expect(top.map((a) => a.key), isNot(contains('bruno')));
      // Back in: identical to the pinned October numbers.
      await setExcluded('Gamma', false);
      expect((await stats.period(StatsPeriod.month(2026, 10))).playedMs, 750000);
    });

    test('topArtistsSince falls back to play_count without the excluded', () async {
      await db.customStatement('DELETE FROM plays');
      expect((await stats.topArtistsSince(DateTime(2026, 1, 1))).map((a) => a.key), contains('bruno'));
      await setExcluded('Gamma', true);
      await setExcluded('Delta', true);
      expect((await stats.topArtistsSince(DateTime(2026, 1, 1))).map((a) => a.key), isNot(contains('bruno')));
    });

    test('Highlights top tracks skip the excluded; Daylist listens and Resume do not', () async {
      final lib = LibraryQueries(db);
      await setExcluded('Alpha', true);
      expect([for (final t in await lib.watchTopTracks().first) t.title], isNot(contains('Alpha')));
      final listens = await stats.listensSince(DateTime(2026, 1, 1));
      expect(listens.where((l) => l.trackId == id['Alpha']), isNotEmpty);
      await listen('Alpha', _ms(2026, 11, 1), 1000); // latest play overall
      // Resume's SQL (fixed `since`, no real clock).
      final resume = await db.customSelect(lastPlayPerContextSql, variables: [Variable.withInt(0)]).get();
      expect(resume.any((r) => r.read<int>('id') == id['Alpha']), isTrue);
    });
  });
}
