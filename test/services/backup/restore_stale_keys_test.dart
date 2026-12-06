import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

// Characterization (phase 181.5, F-307/F-308): what «Sostituisci» leaves behind and how a failed apply or a newer backup behaves today.
final _v14 = File('test/fixtures/backup/v14_backup.zip');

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

  test('«Sostituisci» keeps the id-bound keys of the replaced database when the backup has none', () async {
    // CHAR-DEFECT F-307: flips on purpose in phase 193 (the six per-track keys flipped in 189, F-306)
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
      'offlinePlaylists': ['s:9'],
      // These are the ones the restore does clear (D-424, D-472, F-306).
      'playlistSorts': '{"9":"alpha:asc"}',
      'unsyncedLyrics': ['99'],
      'handWrittenLyrics': ['99'],
      'manualRomanization': '{"99":"x"}',
    };
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', ...stale});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_v14, staging);
    expect(await apply(prefs), isTrue);

    const cleared = {'playlistSorts', 'unsyncedLyrics', 'handWrittenLyrics', 'manualRomanization', 'reviewDismissed', 'reviewChecked', 'notDuplicates'};
    for (final k in cleared) {
      expect(prefs.containsKey(k), isFalse, reason: '$k is cleared today');
    }
    for (final k in stale.keys.where((k) => !cleared.contains(k))) {
      expect(prefs.get(k), stale[k], reason: '$k still names ids of the database that was replaced');
    }
  });

  test('«Sostituisci» from a backup without a session drops this device\'s playbackSession (F-1301)', () async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', 'playbackSession': '{"ids":[7,8]}'});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_v14, staging); // from before 191: no session of its own
    expect(await apply(prefs), isTrue);
    expect(prefs.containsKey('playbackSession'), isFalse, reason: 'else it would win over the backup\'s lastQueueIds');
  });

  test('applyPendingRestore loses the staging at the first error: no second try, the old database stays', () async {
    // CHAR-DEFECT F-308: flips on purpose in phase 193
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', 'theme': 'light'});
    final prefs = await SharedPreferences.getInstance();
    dbFile.writeAsStringSync('current database');
    await stageFullRestore(_v14, staging);
    File(p.join(staging.path, 'codecore.sqlite')).writeAsStringSync('this is not a database');

    expect(await apply(prefs), isFalse);
    expect(staging.existsSync(), isFalse, reason: 'the staged copy is deleted on the first failure');
    expect(dbFile.readAsStringSync(), 'current database', reason: 'the rollback keeps the original');
    expect(prefs.getString('theme'), 'light');
    expect(await apply(prefs), isFalse, reason: 'nothing is left to retry at the next start');
  });

  test('a half-extracted staging (no ready marker) is deleted at start-up and nothing is applied', () async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_v14, staging);
    File(p.join(staging.path, 'ready')).deleteSync();
    expect(await apply(prefs), isFalse);
    expect(staging.existsSync(), isFalse);
  });

  test('a backup of a newer schema is refused with the same RestoreException as a non-backup', () async {
    // CHAR-DEFECT F-308: flips on purpose in phase 193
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
    expect(a!.message, contains('newer app'));
    expect(b!.message, contains('manifest.json missing'));
    // The Settings page catches `RestoreException` and shows `restoreNotBackup` for both: the type cannot tell them apart.
    expect(a.runtimeType, b.runtimeType);
  });

  test('a staged database newer than the app is not applied and its staging is deleted', () async {
    // CHAR-DEFECT F-308: flips on purpose in phase 193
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
}
