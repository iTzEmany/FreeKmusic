import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/services/library/track_file_sync.dart';
import 'package:codecore/services/tags/fingerprinter.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late TrackTraitsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackTraitsRepository(db);
  });
  tearDown(() => db.close());

  Future<int> song({
    String? path,
    int kind = 0,
    bool missing = false,
    bool ignored = false,
    String? lyrics,
    String? synced,
  }) async {
    final n = (await db.customSelect('SELECT COUNT(*) c FROM tracks').getSingle()).read<int>('c');
    return db
        .into(db.tracks)
        .insert(
          TracksCompanion.insert(
            path: path ?? '/m/$n.mp3',
            title: 't$n',
            albumKey: 'k',
            format: 'mp3',
            sizeBytes: 100,
            mtimeMs: 1000,
            addedAt: 1,
            kind: Value(kind),
            missing: Value(missing),
            ignored: Value(ignored),
            lyricsPlain: Value(lyrics),
            lyricsSynced: Value(synced),
          ),
        );
  }

  Future<PendingMeasure> measure(int id, {double? bpm = 100, double intensity = 50}) async {
    final r = await db.customSelect('SELECT path, size_bytes, mtime_ms FROM tracks WHERE id = $id').getSingle();
    final t = (
      id: id,
      path: r.read<String>('path'),
      sizeBytes: r.read<int>('size_bytes'),
      mtimeMs: r.read<int>('mtime_ms'),
    );
    await repo.saveMeasure(t, bpm: bpm, intensity: intensity);
    return t;
  }

  Future<PendingMeasure?> first({Set<int> skip = const {}}) async =>
      (await repo.pendingSongs(skip: skip)).firstOrNull;
  Future<TrackTraits> traits(int id) => repo.watchTraits(id).first;
  Future<void> sql(String s) async {
    await db.customStatement(s);
    db.markTablesUpdated(db.allTables); // a raw statement tells the open streams nothing
  }

  Future<Map<String, Object?>> row(int id) async =>
      (await db.customSelect('SELECT * FROM track_traits WHERE track_id = $id').getSingle()).data;

  group('allSounds', () {
    test('9 measured songs give 3 per level; hand values, voice, languages and year', () async {
      final ids = [for (var i = 0; i < 9; i++) await song()];
      for (var i = 0; i < 9; i++) {
        await measure(ids[i], intensity: i.toDouble());
      }
      var all = await repo.allSounds();
      expect([for (final id in ids) all[id]!.level], [0, 0, 0, 1, 1, 1, 2, 2, 2]);

      final bare = await song(lyrics: 'la la');
      final gone = await song(missing: true);
      await sql('UPDATE tracks SET year = 1974 WHERE id = $bare');
      await sql("UPDATE track_traits SET my_bpm = 66, my_level = 2, my_lang = 'it', lang = 'en', lang2 = 'fr' "
          'WHERE track_id = ${ids.first}');
      all = await repo.allSounds();
      expect(all.containsKey(gone), isFalse);
      final s = all[ids.first]!;
      expect((s.bpm, s.level, s.sung, s.year), (66.0, 2, null, null));
      expect(s.langs, ['it']);
      final b = all[bare]!;
      expect((b.bpm, b.level, b.sung, b.year), (null, null, true, 1974));
      expect(b.langs, isEmpty);
    });
  });

  group('pending', () {
    test('no row, changed size, changed mtime and old measure_version are pending', () async {
      final id = await song();
      expect((await first())?.id, id);
      await measure(id);
      expect(await repo.pendingCount(), 0);
      expect(await first(), isNull);
      for (final change in [
        'UPDATE tracks SET size_bytes = 101',
        'UPDATE tracks SET mtime_ms = 1001',
        'UPDATE track_traits SET measure_version = 0',
      ]) {
        await measure(id);
        await sql(change);
        expect(await repo.pendingCount(), 1, reason: change);
      }
    });

    test('a file the scan could not read (size and mtime 0) is tried once, then listed as unreadable', () async {
      final id = await song();
      await sql('UPDATE tracks SET size_bytes = 0, mtime_ms = 0 WHERE id = $id');
      await repo.saveMeasureError((await first())!, 'cannot decode');
      expect(await repo.pendingCount(), 0);
      final p = await repo.watchProgress().first;
      expect((p.done, p.total, p.unreadable), (1, 1, 1));
      await sql('UPDATE tracks SET size_bytes = 100, mtime_ms = 1000 WHERE id = $id');
      expect(await repo.pendingCount(), 1);
    });

    test('missing, hidden, episodes, streams and unsupported formats are not pending', () async {
      await song(missing: true);
      await song(ignored: true);
      await song(kind: 1);
      await song(kind: 2);
      await song(path: '/m/a.opus');
      await song(path: '/m/b.WEBM');
      final hidden = await song();
      await sql('UPDATE tracks SET hidden_by_folder = 1 WHERE id = $hidden');
      expect(await repo.pendingCount(), 0);
    });

    test('the SQL format filter agrees with Fingerprinter.supports', () async {
      final paths = ['/a.mp3', '/a.flac', '/a.m4a', '/a.ogg', '/a.opus', '/a.OPUS', '/a.webm', '/opus.mp3'];
      for (final path in paths) {
        await song(path: path);
      }
      final found = <String>{};
      final skip = <int>{};
      for (var t = await first(); t != null; t = await first(skip: skip)) {
        found.add(t.path);
        skip.add(t.id);
      }
      expect(found, paths.where(Fingerprinter.supports).toSet());
    });

    test('songs come in blocks, by id, without the skipped ones', () async {
      final ids = [for (var i = 0; i < 5; i++) await song()];
      final block = await repo.pendingSongs(limit: 2, skip: {ids[0], ids[2]});
      expect(block.map((t) => t.id), [ids[1], ids[3]]);
    });

    test('mtime 0 (cover cache emptied) is not pending and the measures stay', () async {
      final measured = await song(), unmeasured = await song();
      await measure(measured);
      await sql('UPDATE tracks SET mtime_ms = 0');
      expect(await repo.pendingCount(), 0);
      expect(await repo.watchProgress().first, (done: 1, total: 2, unsupported: 0, unreadable: 0));
      // A tag write meanwhile keeps it fresh.
      await stampTrack(db, '/m/0.mp3', const FileStamp(200, 1000));
      expect((await row(measured))['measured_size'], 200);
      await sql('UPDATE tracks SET mtime_ms = 1000');
      expect((await repo.pendingSongs()).map((t) => t.id), [unmeasured]);
    });

    test('a saved error is not retried until the file changes', () async {
      final id = await song();
      await repo.saveMeasureError((await first())!, 'unreadable');
      expect(await repo.pendingCount(), 0);
      await sql('UPDATE tracks SET mtime_ms = 2000 WHERE id = $id');
      expect(await repo.pendingCount(), 1);
    });

    test('a new measure does not touch the manual and text columns (R-428)', () async {
      final id = await song();
      await measure(id);
      await sql("UPDATE track_traits SET my_bpm = 142, my_level = 2, my_voice = 0, my_lang = 'it', "
          "my_lang2 = 'en', my_updated_at = 7, lang = 'fr', text_version = 1");
      await measure(id, bpm: 90, intensity: 10);
      final r = await row(id);
      expect(
        [r['my_bpm'], r['my_level'], r['my_voice'], r['my_lang'], r['my_lang2'], r['my_updated_at']],
        [142, 2, 0, 'it', 'en', 7],
      );
      expect([r['bpm'], r['lang'], r['text_version']], [90, 'fr', 1]);
    });

    test('a measure of a deleted track is dropped', () async {
      final id = await song();
      final t = (await first())!;
      await sql('DELETE FROM tracks WHERE id = $id');
      await repo.saveMeasure(t, bpm: 1, intensity: 1);
      expect(await db.select(db.trackTraitsTable).get(), isEmpty);
    });
  });

  group('stampTrack', () {
    test('a fresh measure stays fresh after a tag write', () async {
      final id = await song();
      await measure(id);
      await stampTrack(db, '/m/0.mp3', const FileStamp(200, 2000));
      expect(await repo.pendingCount(), 0);
      expect((await row(id))['measured_size'], 200);
    });

    test('a stale measure stays stale', () async {
      final id = await song();
      await measure(id);
      await sql('UPDATE tracks SET mtime_ms = 1500');
      await stampTrack(db, '/m/0.mp3', const FileStamp(200, 2000));
      expect(await repo.pendingCount(), 1);
      expect((await row(id))['measured_size'], 100);
    });
  });

  group('languages', () {
    Future<void> readAll({String? main = 'en'}) async => repo.saveLanguages({
      for (final t in await repo.staleTexts()) t.id: (main: main, second: null),
    });

    test('a changed text is stale, the same text is not', () async {
      final id = await song(lyrics: 'hello');
      await song();
      expect(await repo.staleTexts(), [(id: id, text: 'hello')]);
      await readAll();
      expect(await repo.staleTexts(), isEmpty);
      await sql("UPDATE tracks SET lyrics_plain = 'hello' WHERE id = $id");
      expect(await repo.staleTexts(), isEmpty);
      await sql("UPDATE tracks SET lyrics_plain = 'ciao' WHERE id = $id");
      expect(await repo.staleTexts(), [(id: id, text: 'ciao')]);
    });

    test('synced lyrics count, and a measured song gets its text later', () async {
      final id = await song();
      await measure(id);
      await readAll(main: null);
      await sql("UPDATE tracks SET lyrics_synced = '[00:01.00]ciao' WHERE id = $id");
      expect(await repo.staleTexts(), [(id: id, text: '[00:01.00]ciao')]);
    });

    test('a removed text leaves the languages unknown', () async {
      final id = await song(lyrics: 'hello');
      await readAll();
      expect((await traits(id)).langs, ['en']);
      await sql('UPDATE tracks SET lyrics_plain = NULL');
      expect(await repo.staleTexts(), [(id: id, text: '')]);
      await readAll(main: null);
      expect((await traits(id)).langs, isEmpty);
    });

    test('texts handed out and never saved (app killed) are handed out again', () async {
      final id = await song(lyrics: 'hello');
      expect(await repo.staleTexts(), [(id: id, text: 'hello')]);
      expect(await repo.staleTexts(), [(id: id, text: 'hello')]);
    });

    test('a text changed between staleTexts and saveLanguages stays stale', () async {
      final id = await song(lyrics: 'hello');
      await repo.staleTexts();
      await sql("UPDATE tracks SET lyrics_plain = 'ciao'");
      await repo.saveLanguages({id: (main: 'en', second: null)});
      expect(await repo.staleTexts(), [(id: id, text: 'ciao')]);
      expect((await traits(id)).langs, isEmpty);
    });
  });

  group('effective values', () {
    test('voice: sung with a text, instrumental by flag, else unknown (R-430)', () async {
      final sung = await song(lyrics: 'la');
      final instrumental = await song();
      final unknown = await song();
      await sql('INSERT INTO track_enrich (track_id, instrumental) VALUES ($instrumental, 1), ($sung, 1)');
      expect([(await traits(sung)).sung, (await traits(sung)).voiceSource], [true, TraitSource.lyrics]);
      expect([(await traits(instrumental)).sung, (await traits(instrumental)).voiceSource], [false, TraitSource.flag]);
      expect((await traits(unknown)).sung, isNull);
      await sql("UPDATE tracks SET lyrics_plain = 'la' WHERE id = $instrumental");
      expect((await traits(instrumental)).sung, true);
    });

    test('BPM: hand, then measure, then Deezer (R-433)', () async {
      final id = await song();
      Future<List<Object?>> bpm() async => [(await traits(id)).bpm, (await traits(id)).bpmSource];
      expect(await bpm(), [null, null]);
      await sql("INSERT INTO track_enrich (track_id, details) VALUES ($id, '{\"bpm\":140}')");
      expect(await bpm(), [140, TraitSource.deezer]);
      await measure(id, bpm: 71);
      expect(await bpm(), [71, TraitSource.measured]);
      await sql('UPDATE track_traits SET my_bpm = 142');
      expect(await bpm(), [142, TraitSource.manual]);
      await sql('UPDATE track_traits SET my_bpm = NULL');
      expect(await bpm(), [71, TraitSource.measured]);
    });

    test('a hand language replaces the whole pair', () async {
      final id = await song();
      await sql("INSERT INTO track_traits (track_id, lang, lang2) VALUES ($id, 'en', 'fr')");
      expect((await traits(id)).langs, ['en', 'fr']);
      await sql("UPDATE track_traits SET my_lang = 'it'");
      final t = await traits(id);
      expect([t.langs, t.langsSource], [['it'], TraitSource.manual]);
    });

    test('levels are thirds of the measured songs; a hand level moves no bound', () async {
      final ids = <int>[];
      for (var i = 0; i < 9; i++) {
        ids.add(await song());
        await measure(ids.last, intensity: i * 10.0);
      }
      Future<List<int?>> levels() async => [for (final id in ids) (await traits(id)).level];
      expect(await levels(), [0, 0, 0, 1, 1, 1, 2, 2, 2]);
      await sql('UPDATE track_traits SET my_level = 2 WHERE track_id = ${ids.first}');
      expect(await levels(), [2, 0, 0, 1, 1, 1, 2, 2, 2]);
      expect((await traits(ids.first)).levelSource, TraitSource.manual);
    });

    test('ties at the ends stay at the ends', () async {
      final ids = [for (var i = 0; i < 6; i++) await song()];
      Future<List<int?>> levels(List<double> scores) async {
        for (var i = 0; i < ids.length; i++) {
          await measure(ids[i], intensity: scores[i]);
        }
        return [for (final id in ids) (await traits(id)).level];
      }

      expect(await levels([0, 0, 0, 0, 40, 60]), [0, 0, 0, 0, 2, 2]);
      expect(await levels([10, 20, 100, 100, 100, 100]), [0, 0, 2, 2, 2, 2]);
    });

    test('with no visible measured song the level is unknown', () async {
      final id = await song();
      await measure(id, intensity: 10);
      await sql('UPDATE tracks SET hidden_by_folder = 1');
      expect((await traits(id)).level, isNull);
    });

    test('a hand voice wins over the lyrics', () async {
      final id = await song(lyrics: 'la');
      await sql('INSERT INTO track_traits (track_id, my_voice) VALUES ($id, 0)');
      final t = await traits(id);
      expect([t.sung, t.voiceSource], [false, TraitSource.manual]);
    });

    test('levels with 0, 1 and 2 measured songs', () async {
      final a = await song(), b = await song();
      expect((await traits(a)).level, isNull);
      await measure(a, intensity: 10);
      expect((await traits(a)).level, 0);
      await measure(b, intensity: 20);
      expect([(await traits(a)).level, (await traits(b)).level], [0, 2]);
    });
  });

  test('while writes keep coming the watched values are read once a second, the last one too', () {
    fakeAsync((async) {
      // Its own database: the streams and timers must live in the fake zone.
      final own = AppDatabase(NativeDatabase.memory());
      final seen = <int>[];
      final sub = TrackTraitsRepository(own).watchProgress().listen((p) => seen.add(p.total));
      async.flushMicrotasks();
      for (var i = 0; i < 5; i++) {
        unawaited(
          own.into(own.tracks).insert(
            TracksCompanion.insert(
              path: '/m/$i.mp3',
              title: 't',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
            ),
          ),
        );
        async.elapse(const Duration(milliseconds: 100));
      }
      expect(seen, [0], reason: 'writes within a second of a read wait');
      async.elapse(const Duration(seconds: 2));
      expect(seen, [0, 5]);
      unawaited(sub.cancel());
      unawaited(own.close());
      async.elapse(const Duration(seconds: 2));
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('progress counts', () async {
    final done = await song();
    final failed = await song();
    await song();
    await song(path: '/m/a.opus');
    await song(missing: true);
    await measure(done);
    final bad = await measure(failed);
    await repo.saveMeasureError(bad, 'unreadable');
    expect(await repo.watchProgress().first, (done: 2, total: 3, unsupported: 1, unreadable: 1));
  });
}
