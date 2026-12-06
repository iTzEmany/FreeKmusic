import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/not_duplicate_repository.dart';
import 'package:codecore/data/repositories/track_marks_repository.dart';
import 'package:codecore/data/settings/legacy_id_prefs_import.dart';
import 'package:codecore/services/backup/backup_service.dart' show kDeviceBoundKeys;
import 'package:codecore/services/backup/restore_service.dart';
import 'package:codecore/services/share/move_apply.dart';
import 'package:codecore/services/share/settings_sync.dart' show syncedSettingKeys;
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

// F-306 (189.2): the six per-track preferences are copied into track_user_marks / not_duplicate_pairs, verified,
// and only then flagged; the preferences are never written, so a return to 1.9.0 finds them whole.

const _six = ['manualRomanization', 'handWrittenLyrics', 'unsyncedLyrics', 'reviewDismissed', 'reviewChecked', 'notDuplicates'];

Future<List<int>> _tracks(AppDatabase db, int n) async {
  await db.batch((b) => b.insertAll(db.tracks, [
    for (var i = 1; i <= n; i++)
      TracksCompanion.insert(path: '/m/$i.mp3', title: 't$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1),
  ]));
  return [for (final r in await db.customSelect('SELECT id FROM tracks ORDER BY id').get()) r.read<int>('id')];
}

Future<Map<String, Object?>> _tableDump(AppDatabase db) async => {
  'marks': [for (final r in await db.customSelect('SELECT * FROM track_user_marks ORDER BY track_id').get()) r.data],
  'pairs': [for (final r in await db.customSelect('SELECT * FROM not_duplicate_pairs ORDER BY track_a, track_b').get()) r.data],
};

Map<String, Object?> _sixOf(SharedPreferences prefs) => {for (final k in _six) k: prefs.get(k)};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await _tracks(db, 6); // ids 1..6
  });
  tearDown(() => db.close());

  /// 1.9.0 preferences: 99 and 98 are tracks deleted since.
  Future<SharedPreferences> prefs19({Map<String, Object> extra = const {}}) async {
    SharedPreferences.setMockInitialValues({
      'manualRomanization': '{"1":"an nyeong","2":"","99":"gone"}',
      'handWrittenLyrics': ['1', '3', '99'],
      'unsyncedLyrics': ['2'],
      'reviewDismissed': ['4', '5', '98'],
      'reviewChecked': ['5', '6'],
      'notDuplicates': ['1,2,3', '4,99', '5,6,98'],
      ...extra,
    });
    return SharedPreferences.getInstance();
  }

  test('counts equal the valid preference entries, ids of deleted tracks dropped, flag set to 29', () async {
    final prefs = await prefs19();
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    final marks = TrackMarksRepository(db);
    expect(await marks.romanizations(), {1: 'an nyeong', 2: ''});
    expect(await marks.marked(TrackMark.lyricsHandWritten), {1, 3});
    expect(await marks.marked(TrackMark.lyricsUnsynced), {2});
    expect(await marks.marked(TrackMark.reviewDismissed), {4, 5});
    expect(await marks.marked(TrackMark.reviewChecked), {5, 6});
    // «4,99» has one track left: no pair; «5,6,98» keeps the pair of the two left.
    expect(await NotDuplicateRepository(db).pairs(), {(1, 2), (1, 3), (2, 3), (5, 6)});
    expect(prefs.getInt(idPrefsImportedKey), 29);
  });

  test('the jump 1.9.0 -> now (no flag): copy, verification and cleanup in the same start; the flag stays', () async {
    final prefs = await prefs19();
    expect(prefs.containsKey(idPrefsImportedKey), isFalse);
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(prefs.getKeys(), {idPrefsImportedKey}, reason: 'the six keys are pruned');
    expect(await NotDuplicateRepository(db).pairs(), hasLength(4));
    expect(await TrackMarksRepository(db).marked(TrackMark.reviewChecked), {5, 6});
  });

  test('flag 29 and the database holds everything: the keys go (cleanup mode); more data in the database is fine', () async {
    final prefs = await prefs19(extra: {idPrefsImportedKey: 29});
    await LegacyIdPrefsImport(db, prefs).run(force: true); // fills the tables
    await prefs.setInt(idPrefsImportedKey, 29);
    await prefs.setStringList('reviewChecked', ['5']); // 1.9.0-style leftovers, a subset of the database
    await TrackMarksRepository(db).setMark(1, TrackMark.reviewChecked, true); // written on its own since 189.3
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(prefs.getKeys(), {idPrefsImportedKey});
  });

  test('flag 29 and a key holds something the database lacks: the cleanup merges once and rechecks (no stuck state)', () async {
    final prefs = await prefs19(extra: {idPrefsImportedKey: 29}); // tables empty
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(prefs.getKeys(), {idPrefsImportedKey});
    expect((await _tableDump(db))['pairs'], hasLength(4));
    expect(await TrackMarksRepository(db).marked(TrackMark.lyricsUnsynced), {2});
  });

  test('idempotent: a start after the cleanup changes nothing and a v29+ restore (no keys, flag cleared) never empties the database', () async {
    final prefs = await prefs19();
    await LegacyIdPrefsImport(db, prefs).run();
    final first = await _tableDump(db);
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(await _tableDump(db), first);
    await prefs.remove(idPrefsImportedKey); // what a restore does; the new backup has no keys
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(await _tableDump(db), first);
    expect(prefs.getInt(idPrefsImportedKey), 29);
  });

  test('a failure midway leaves the tables as they were, the flag unset and the preferences intact; the next start copies', () async {
    final prefs = await prefs19();
    await TrackMarksRepository(db).setRomanization(6, 'earlier');
    await NotDuplicateRepository(db).dismiss([4, 6]);
    final tables = await _tableDump(db);
    final before = _sixOf(prefs);
    for (final step in ['marks', 'pairs']) {
      final ok = await LegacyIdPrefsImport(db, prefs, onStep: (s) {
        if (s == step) throw StateError('killed at $s');
      }).run();
      expect(ok, isFalse);
      expect(await _tableDump(db), tables, reason: 'rolled back at $step');
      expect(prefs.containsKey(idPrefsImportedKey), isFalse);
      expect(_sixOf(prefs), before);
    }
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(prefs.getInt(idPrefsImportedKey), 29);
    expect(await TrackMarksRepository(db).romanizations(), {1: 'an nyeong', 2: '', 6: 'earlier'}, reason: 'merged: what the tables had stays');
    expect(await NotDuplicateRepository(db).pairs(), containsAll([(4, 6), (1, 2)]));
  });

  test('a check that does not match leaves the flag unset (retried at the next start)', () async {
    final prefs = await prefs19();
    // A row that vanishes after its insert: the copy commits but the counts differ.
    await db.customStatement(
      'CREATE TRIGGER lose_one AFTER INSERT ON track_user_marks WHEN NEW.track_id = 3 '
      'BEGIN DELETE FROM track_user_marks WHERE track_id = 3; END',
    );
    expect(await LegacyIdPrefsImport(db, prefs).run(), isFalse);
    expect(prefs.containsKey(idPrefsImportedKey), isFalse);
    await db.customStatement('DROP TRIGGER lose_one');
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
  });

  for (final (name, trigger) in [
    ('a lost transliteration', 'CREATE TRIGGER lose_one AFTER INSERT ON track_user_marks WHEN NEW.track_id = 2 '
        'BEGIN UPDATE track_user_marks SET romanization = NULL WHERE track_id = 2; END'),
    ('a lost pair', 'CREATE TRIGGER lose_one AFTER INSERT ON not_duplicate_pairs WHEN NEW.track_a = 1 AND NEW.track_b = 2 '
        'BEGIN DELETE FROM not_duplicate_pairs WHERE track_a = 1 AND track_b = 2; END'),
  ]) {
    test('the check catches $name: flag unset', () async {
      final prefs = await prefs19();
      await db.customStatement(trigger);
      expect(await LegacyIdPrefsImport(db, prefs).run(), isFalse);
      expect(prefs.containsKey(idPrefsImportedKey), isFalse);
    });
  }

  test('one unreadable key (wrong type) is logged and empty: the other five copy and all six are pruned', () async {
    final prefs = await prefs19(extra: {'notDuplicates': 'not a list'});
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(prefs.getKeys(), {idPrefsImportedKey});
    expect(await TrackMarksRepository(db).marked(TrackMark.reviewChecked), {5, 6});
    expect(await TrackMarksRepository(db).romanizations(), {1: 'an nyeong', 2: ''});
    expect(await NotDuplicateRepository(db).pairs(), isEmpty);
  });

  test('unreadable manualRomanization (bad JSON, or not a string) is dropped too; the other keys copy', () async {
    for (final bad in <Object>['not json', 5, '[1]']) {
      final prefs = await prefs19(extra: {'manualRomanization': bad});
      await db.customStatement('DELETE FROM track_user_marks');
      expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue, reason: '$bad');
      expect(prefs.getKeys(), {idPrefsImportedKey}, reason: '$bad');
      expect(await TrackMarksRepository(db).romanizations(), isEmpty);
      expect(await TrackMarksRepository(db).marked(TrackMark.lyricsHandWritten), {1, 3});
    }
  });

  test('a flag of the wrong type is treated as unset (it does not block forever)', () async {
    final prefs = await prefs19(extra: {idPrefsImportedKey: 'oops'});
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(prefs.getInt(idPrefsImportedKey), 29);
    expect(prefs.getKeys(), {idPrefsImportedKey});
    expect(await TrackMarksRepository(db).marked(TrackMark.reviewDismissed), {4, 5});
  });

  test('partial keys never erase the tables: only reviewDismissed is left, a forced run keeps the rest and adds', () async {
    final marks = TrackMarksRepository(db);
    await marks.setRomanization(1, 'kept');
    await marks.setMark(3, TrackMark.lyricsHandWritten, true);
    await NotDuplicateRepository(db).dismiss([1, 2]);
    SharedPreferences.setMockInitialValues({'reviewDismissed': ['5']});
    final prefs = await SharedPreferences.getInstance();
    expect(await LegacyIdPrefsImport(db, prefs).run(force: true), isTrue);
    expect(await marks.romanizations(), {1: 'kept'});
    expect(await marks.marked(TrackMark.lyricsHandWritten), {3});
    expect(await marks.marked(TrackMark.reviewDismissed), {5});
    expect(await NotDuplicateRepository(db).pairs(), {(1, 2)});
    expect(prefs.getKeys(), {idPrefsImportedKey});
  });

  test('a restored 1.9.1-style backup (the keys plus a database that holds more) keeps the database\'s extra rows', () async {
    final marks = TrackMarksRepository(db);
    await marks.setRomanization(6, 'only in db');
    await marks.setMark(6, TrackMark.reviewChecked, true);
    await NotDuplicateRepository(db).dismiss([5, 6]);
    final prefs = await prefs19(); // a restore cleared the flag; the backup's settings brought the keys
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(await marks.romanizations(), {1: 'an nyeong', 2: '', 6: 'only in db'});
    expect(await marks.marked(TrackMark.reviewChecked), {5, 6});
    expect(await NotDuplicateRepository(db).pairs(), {(1, 2), (1, 3), (2, 3), (5, 6)});
  });

  test('a romanization of the preferences overwrites the database one; if the write is lost the keys stay (text mismatch)', () async {
    final prefs = await prefs19(extra: {idPrefsImportedKey: 29, 'manualRomanization': '{"1":"new text"}'});
    await TrackMarksRepository(db).setRomanization(1, 'old text');
    await db.customStatement('CREATE TRIGGER ignore_upd BEFORE UPDATE ON track_user_marks BEGIN SELECT RAISE(IGNORE); END');
    expect(await LegacyIdPrefsImport(db, prefs).run(), isFalse);
    expect(prefs.containsKey('manualRomanization'), isTrue);
    expect(await TrackMarksRepository(db).romanizations(), {1: 'old text'});
    await db.customStatement('DROP TRIGGER ignore_upd');
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(await TrackMarksRepository(db).romanizations(), {1: 'new text'});
    expect(prefs.getKeys(), {idPrefsImportedKey});
  });

  test('a second run is idempotent; with the flag set nothing is read again unless forced', () async {
    final prefs = await prefs19();
    await LegacyIdPrefsImport(db, prefs).run();
    final first = await _tableDump(db);
    expect(await LegacyIdPrefsImport(db, prefs).run(force: true), isTrue);
    expect(await _tableDump(db), first);
    // A 1.9.0 wrote the key meanwhile: without force the flag wins, with force (v29 step ran again) it is copied.
    await prefs.setStringList('unsyncedLyrics', ['2', '6']);
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue); // the cleanup merges it in
    expect(await TrackMarksRepository(db).marked(TrackMark.lyricsUnsynced), {2, 6});
    final withSix = await _tableDump(db);
    await prefs.setStringList('unsyncedLyrics', ['2', '6']);
    await LegacyIdPrefsImport(db, prefs).run(force: true);
    expect(await _tableDump(db), withSix, reason: 'the full tables, not only one mark');
    expect(withSix['pairs'], first['pairs']);
  });

  test('no preferences: empty tables, flag set', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(await LegacyIdPrefsImport(db, prefs).run(), isTrue);
    expect(await _tableDump(db), {'marks': <Object>[], 'pairs': <Object>[]});
    expect(prefs.getInt(idPrefsImportedKey), 29);
  });

  test('the v29 step tells main to copy again (a 1.9.0 put the version back), a fresh database does not', () async {
    expect(db.v29StepRan, isFalse);
    final file = File(p.join(Directory.systemTemp.createTempSync('v29again').path, 'db.sqlite'));
    addTearDown(() => file.parent.deleteSync(recursive: true));
    final first = AppDatabase(NativeDatabase(file));
    await _tracks(first, 1);
    await TrackMarksRepository(first).setMark(1, TrackMark.reviewChecked, true);
    await first.customStatement('PRAGMA user_version = 28');
    await first.close();
    final again = AppDatabase(NativeDatabase(file));
    expect(await TrackMarksRepository(again).marked(TrackMark.reviewChecked), {1}, reason: 'the rerun keeps the rows');
    expect(again.v29StepRan, isTrue);
    await again.close();
  });

  test('a v29 database without the F-306 tables (a phase-188 build) gets them at open; a complete one does not rerun', () async {
    final file = File(p.join(Directory.systemTemp.createTempSync('v29ensure').path, 'db.sqlite'));
    addTearDown(() => file.parent.deleteSync(recursive: true));
    final first = AppDatabase(NativeDatabase(file));
    await _tracks(first, 1);
    await first.customStatement('DROP TABLE track_user_marks');
    await first.customStatement('DROP TABLE not_duplicate_pairs');
    await first.close();
    final healed = AppDatabase(NativeDatabase(file));
    await TrackMarksRepository(healed).setMark(1, TrackMark.reviewChecked, true);
    expect(await NotDuplicateRepository(healed).pairs(), isEmpty);
    expect(healed.v29StepRan, isTrue, reason: 'main copies the preferences again');
    await healed.close();
    final complete = AppDatabase(NativeDatabase(file));
    expect(await TrackMarksRepository(complete).marked(TrackMark.reviewChecked), {1});
    expect(complete.v29StepRan, isFalse);
    await complete.close();
  });

  test('10 000 entries: copied and verified, timing printed', () async {
    final big = AppDatabase(NativeDatabase.memory());
    addTearDown(big.close);
    final ids = await _tracks(big, 10000);
    SharedPreferences.setMockInitialValues({
      'manualRomanization': '{${[for (final i in ids.take(2000)) '"$i":"r$i"'].join(',')}}',
      'handWrittenLyrics': [for (final i in ids.take(2000)) '$i'],
      'unsyncedLyrics': [for (final i in ids.skip(2000).take(2000)) '$i'],
      'reviewDismissed': [for (final i in ids.skip(4000).take(2000)) '$i'],
      'reviewChecked': [for (final i in ids.skip(6000).take(1000)) '$i'],
      'notDuplicates': [for (var i = 7000; i < 10000; i += 3) '${ids[i]},${ids[i + 1]},${ids[i + 2]}'],
    });
    final prefs = await SharedPreferences.getInstance();
    final sw = Stopwatch()..start();
    expect(await LegacyIdPrefsImport(big, prefs).run(), isTrue);
    sw.stop();
    // ignore: avoid_print
    print('LegacyIdPrefsImport 10k entries: ${sw.elapsedMilliseconds} ms');
    expect(await NotDuplicateRepository(big).count(), 3000);
  });

  test('settings sync never carries the six keys (foreign ids) nor the flag; backups never carry the flag', () {
    expect(syncedSettingKeys.intersection({..._six, idPrefsImportedKey}), isEmpty);
    expect(kDeviceBoundKeys, contains(idPrefsImportedKey));
  });

  group('restore and move clear the flag', () {
    final v14 = File('test/fixtures/backup/v14_backup.zip');
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('marks_flag'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('applyPendingRestore («Sostituisci», and a move at its restart)', () async {
      // The six keys of the replaced database: the backup has none of them, so none may survive.
      SharedPreferences.setMockInitialValues({
        'deviceId': 'd',
        idPrefsImportedKey: 29,
        'manualRomanization': '{"4":"x"}',
        'handWrittenLyrics': ['4'],
        'unsyncedLyrics': ['4'],
        'reviewDismissed': ['4'],
        'reviewChecked': ['4'],
        'notDuplicates': ['4,5'],
      });
      final prefs = await SharedPreferences.getInstance();
      final staging = Directory(p.join(dir.path, 'restore'));
      await stageFullRestore(v14, staging);
      expect(
        await applyPendingRestore(
          dbFile: File(p.join(dir.path, 'codecore.sqlite')),
          staging: staging,
          prefs: prefs,
          coversDir: Directory(p.join(dir.path, 'covers')),
          schemaVersion: kSchemaVersion,
        ),
        isTrue,
      );
      expect(prefs.containsKey(idPrefsImportedKey), isFalse);
      expect(_sixOf(prefs).values.whereType<Object>(), isEmpty, reason: 'stale ids would be copied onto restored rows');
    });

    test('move «Sostituisci» clears it as soon as the copy is staged', () async {
      SharedPreferences.setMockInitialValues({'deviceId': 'd', idPrefsImportedKey: 29});
      final prefs = await SharedPreferences.getInstance();
      await MoveApply(
        db: db,
        staging: Directory(p.join(dir.path, 'restore')),
        coversDir: Directory(p.join(dir.path, 'covers')),
        scanFolder: (_) async {},
        prefs: prefs,
      ).apply(backupZip: v14, folderMap: const {}, podcastsDir: '/pod', mode: MoveMode.replace);
      expect(prefs.containsKey(idPrefsImportedKey), isFalse);
    });
  });
}
