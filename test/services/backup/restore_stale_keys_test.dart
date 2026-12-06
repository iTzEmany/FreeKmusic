import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

// F-307/F-308 (flipped in 193.3): what «Sostituisci» removes before the backup's settings arrive, how a failed apply is retried and why a backup is refused.
final _v14 = File('test/fixtures/backup/v14_backup.zip');
final _v28 = File('test/fixtures/backup/v28_backup.zip');

void main() {
  late Directory dir;
  late File dbFile;
  late Directory staging;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('rsk');
    dbFile = File(p.join(dir.path, 'codecore.sqlite'));
    staging = Directory(p.join(dir.path, 'restore'));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<bool> apply(SharedPreferences prefs) => applyPendingRestore(
    dbFile: dbFile, staging: staging, prefs: prefs, coversDir: Directory(p.join(dir.path, 'covers')), schemaVersion: kSchemaVersion,
  );

  test('«Sostituisci» removes every id-bound key of the replaced database when the backup has none (F-307)', () async {
    final stale = <String, Object>{
      'reviewDismissed': ['99'],
      'reviewChecked': ['98'],
      'notDuplicates': ['50,51'],
      'lastQueueIds': ['7', '8'],
      'lastQueueUser': 1,
      'lastIndex': 1,
      'lastPositionMs': 5000,
      'lastContextKind': 1,
      'lastContextName': 'Old playlist',
      'lastListKey': 'old',
      'jamAside': '{}',
      'offlinePlaylists': ['s:9', 'p:keep-me'],
      'playlistSorts': '{"9":"alpha:asc"}',
      'unsyncedLyrics': ['99'],
      'handWrittenLyrics': ['99'],
      'manualRomanization': '{"99":"x"}',
    };
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', ...stale});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_v14, staging);
    expect(await apply(prefs), isTrue);

    for (final k in stale.keys.where((k) => k != 'offlinePlaylists')) {
      expect(prefs.containsKey(k), isFalse, reason: '$k names ids of the database that was replaced');
    }
    expect(prefs.getStringList('offlinePlaylists'), ['p:keep-me'], reason: 'only the `s:<id>` marks go; `p:<uuid>` ones are portable');
  });

  test('«Sostituisci» keeps the timers of this device (jamLatencyMs) and takes the ids the backup itself carries', () async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', 'jamLatencyMs': 120, 'lastQueueIds': ['7']});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_v28, staging);
    expect(await apply(prefs), isTrue);
    expect(prefs.getInt('jamLatencyMs'), 120);
    expect(prefs.getStringList('lastQueueIds'), ['1', '2', '3'], reason: 'the backup\'s own queue arrives after the removal');
  });

  test('«Sostituisci» from a backup without a session drops this device\'s playbackSession (F-1301)', () async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', 'playbackSession': '{"ids":[7,8]}'});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_v14, staging); // from before 191: no session of its own
    expect(await apply(prefs), isTrue);
    expect(prefs.containsKey('playbackSession'), isFalse, reason: 'else it would win over the backup\'s lastQueueIds');
  });

  test('a staged copy that is no database is refused before the swap: the old database stays and the staging goes', () async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', 'theme': 'light'});
    final prefs = await SharedPreferences.getInstance();
    dbFile.writeAsStringSync('current database');
    await stageFullRestore(_v14, staging);
    File(p.join(staging.path, 'codecore.sqlite')).writeAsStringSync('this is not a database');

    expect(await apply(prefs), isFalse);
    expect(staging.existsSync(), isFalse, reason: 'nothing was replaced: nothing to retry');
    expect(dbFile.readAsStringSync(), 'current database', reason: 'the rollback keeps the original');
    expect(prefs.getString('theme'), 'light');
  });

  test('a step after the swap that fails keeps the staging; the next start finishes it (F-308)', () async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', 'theme': 'light'});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_v14, staging);
    final settings = File(p.join(staging.path, 'settings.json'));
    final good = settings.readAsStringSync();
    settings.writeAsStringSync('{ not json');

    expect(await apply(prefs), isFalse);
    expect(staging.existsSync(), isTrue, reason: 'the settings are still to be applied');
    expect(dbFile.existsSync(), isTrue, reason: 'the database already is the restored one');

    settings.writeAsStringSync(good);
    final dbBytes = dbFile.readAsBytesSync();
    expect(await apply(prefs), isTrue);
    expect(staging.existsSync(), isFalse);
    expect(dbFile.readAsBytesSync(), dbBytes, reason: 'the retry does not swap the database again');
    expect(File('${dbFile.path}.before-restore').existsSync(), isFalse, reason: 'there was no database before');
    expect(prefs.getString('theme'), isNot('light'), reason: 'the backup\'s settings arrived on the retry');
  });

  test('a step that keeps failing is given up after three starts', () async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_v14, staging);
    File(p.join(staging.path, 'settings.json')).writeAsStringSync('{ not json');
    for (var i = 0; i < 2; i++) {
      expect(await apply(prefs), isFalse);
      expect(staging.existsSync(), isTrue, reason: 'try ${i + 1}');
    }
    expect(await apply(prefs), isFalse);
    expect(staging.existsSync(), isFalse, reason: 'the third failure ends it');
  });

  test('a half-extracted staging (no ready marker) is deleted at start-up and nothing is applied', () async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_v14, staging);
    File(p.join(staging.path, 'ready')).deleteSync();
    expect(await apply(prefs), isFalse);
    expect(staging.existsSync(), isFalse);
  });

  test('a backup of a newer schema is refused with another reason than a non-backup (F-308)', () async {
    Future<File> forged(String name, Map<String, Object?> manifest) async {
      final a = Archive()..addFile(ArchiveFile.bytes('manifest.json', utf8.encode(jsonEncode(manifest))));
      return File(p.join(dir.path, name))..writeAsBytesSync(ZipEncoder().encode(a));
    }

    final newer = await forged('newer.zip', {'backupFormat': 1, 'schemaVersion': kSchemaVersion + 1});
    final junk = File(p.join(dir.path, 'junk.zip'))..writeAsStringSync('not a zip');
    RestoreException? a, b;
    try {
      await inspectBackup(newer, deviceId: 'x', schemaVersion: kSchemaVersion);
    } on RestoreException catch (e) {
      a = e;
    }
    try {
      await inspectBackup(junk, deviceId: 'x', schemaVersion: kSchemaVersion);
    } on RestoreException catch (e) {
      b = e;
    }
    expect(a!.reason, RestoreReason.newerApp);
    expect(b!.reason, RestoreReason.notBackup);
    final future = await forged('format.zip', {'backupFormat': 99, 'schemaVersion': 1});
    await expectLater(
      inspectBackup(future, deviceId: 'x', schemaVersion: kSchemaVersion),
      throwsA(isA<RestoreException>().having((e) => e.reason, 'reason', RestoreReason.newerApp)),
    );
    final foreign = await forged('foreign.zip', {'hello': 'world'});
    await expectLater(
      inspectBackup(foreign, deviceId: 'x', schemaVersion: kSchemaVersion),
      throwsA(isA<RestoreException>().having((e) => e.reason, 'reason', RestoreReason.notBackup)),
    );
  });

  test('a staged database newer than the app is not applied and its staging is deleted', () async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
    final prefs = await SharedPreferences.getInstance();
    dbFile.writeAsStringSync('current database');
    await stageFullRestore(_v14, staging);
    expect(
      await applyPendingRestore(dbFile: dbFile, staging: staging, prefs: prefs, coversDir: Directory(p.join(dir.path, 'covers')), schemaVersion: 3),
      isFalse,
    );
    expect(staging.existsSync(), isFalse);
    expect(dbFile.readAsStringSync(), 'current database');
  });

  group('F-308 retries and the copy of the replaced database (193 follow-up)', () {
    late File copy, starts;
    late File blockedCovers; // a file where the covers folder should be: the covers step fails
    setUp(() {
      copy = File('${dbFile.path}.before-restore');
      starts = File('${copy.path}.starts');
      blockedCovers = File(p.join(dir.path, 'covers'));
    });
    Future<bool> applyCovers(SharedPreferences prefs) => applyPendingRestore(
      dbFile: dbFile, staging: staging, prefs: prefs, coversDir: Directory(blockedCovers.path), schemaVersion: kSchemaVersion,
    );
    void withCover() {
      Directory(p.join(staging.path, 'covers')).createSync(recursive: true);
      File(p.join(staging.path, 'covers', 'a.jpg')).writeAsStringSync('c');
    }

    Future<SharedPreferences> staged(Map<String, Object> v) async {
      SharedPreferences.setMockInitialValues(v);
      final prefs = await SharedPreferences.getInstance();
      await stageFullRestore(_v14, staging);
      return prefs;
    }

    test('the db-applied marker is written at the swap, before the later steps', () async {
      final prefs = await staged({'deviceId': 'd'});
      blockedCovers.writeAsStringSync('x');
      withCover();
      expect(await applyCovers(prefs), isFalse);
      expect(File(p.join(staging.path, 'db-applied')).readAsStringSync(), '1');
    });

    test('the copy does not age while the restore waits for its last steps; the start that gives up keeps it', () async {
      final prefs = await staged({'deviceId': 'd'});
      dbFile.writeAsStringSync('orig');
      blockedCovers.writeAsStringSync('x');
      withCover();
      for (var i = 0; i < 2; i++) {
        expect(await applyCovers(prefs), isFalse);
        expect(countStartForBeforeRestore(dbFile, staging: staging), isFalse);
      }
      expect(starts.existsSync(), isFalse, reason: 'pending restore: no start counted');
      expect(await applyCovers(prefs), isFalse); // third failure: given up
      expect(staging.existsSync(), isFalse);
      expect(countStartForBeforeRestore(dbFile, staging: staging), isFalse);
      expect(copy.readAsStringSync(), 'orig', reason: 'the way back is kept');
      expect(starts.readAsStringSync(), '1');
    });

    test('a new restore resets the start counter of the previous one', () async {
      final prefs = await staged({'deviceId': 'd'});
      dbFile.writeAsStringSync('orig');
      copy.writeAsStringSync('older');
      starts.writeAsStringSync('2');
      expect(await apply(prefs), isTrue);
      expect(copy.readAsStringSync(), 'orig');
      expect(starts.existsSync(), isFalse);
      expect(countStartForBeforeRestore(dbFile, staging: staging), isFalse);
      expect(countStartForBeforeRestore(dbFile, staging: staging), isFalse);
      expect(copy.existsSync(), isTrue);
    });

    test('a kill between the two renames (live database missing) keeps the original: the retry uses it', () async {
      final prefs = await staged({'deviceId': 'd'});
      copy.writeAsStringSync('ORIGINAL');
      File('${copy.path}-wal').writeAsStringSync('wal');
      File(p.join(staging.path, 'db-applied')).writeAsStringSync('0');
      expect(await apply(prefs), isTrue);
      expect(copy.readAsStringSync(), 'ORIGINAL', reason: 'the original is the copy of the restore that just ran');
      expect(dbFile.existsSync(), isTrue);
    });

    test('a kill between the renames without the marker: same', () async {
      final prefs = await staged({'deviceId': 'd'});
      copy.writeAsStringSync('ORIGINAL');
      expect(await apply(prefs), isTrue);
      expect(copy.readAsStringSync(), 'ORIGINAL');
    });

    test('a wrong-typed offlinePlaylists is treated as absent: the restore completes with its settings', () async {
      final prefs = await staged({'deviceId': 'd', 'offlinePlaylists': 'x', 'theme': 'light'});
      expect(await apply(prefs), isTrue);
      expect(staging.existsSync(), isFalse);
      expect(prefs.getString('theme'), isNot('light'));
    });

    test('settings.json is applied once: a retry keeps what the user changed meanwhile; independent steps still run', () async {
      final prefs = await staged({'deviceId': 'd', 'theme': 'light'});
      blockedCovers.writeAsStringSync('x');
      withCover();
      expect(await applyCovers(prefs), isFalse);
      final fromBackup = prefs.getString('theme');
      expect(fromBackup, isNot('light'), reason: 'settings did not wait for the failing covers step');
      await prefs.setString('theme', 'mine');
      blockedCovers.deleteSync();
      expect(await apply(prefs), isTrue);
      expect(prefs.getString('theme'), 'mine');
      expect(File(p.join(dir.path, 'covers', 'a.jpg')).existsSync(), isTrue);
    });
  });
}
