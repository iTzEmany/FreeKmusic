import 'dart:io';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

// 193.3: what a full restore stages (F-314), how long the copy of the replaced database lives (F-316) and how the
// zip is read (F-133).
final _v28 = File('test/fixtures/backup/v28_backup.zip');

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('rlo'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('F-314: the device caches of the backup are emptied in the staged database, before the ready marker', () async {
    // v28 backup whose database holds a device inventory.
    final src = Archive();
    final tmp = File(p.join(dir.path, 'src.sqlite'));
    final zipIn = ZipDecoder().decodeBytes(_v28.readAsBytesSync());
    tmp.writeAsBytesSync(zipIn.findFile('codecore.sqlite')!.content as List<int>);
    final raw = sqlite.sqlite3.open(tmp.path);
    raw.execute("INSERT INTO device_inventories (device_id, name, updated_at, total) VALUES ('d1', 'Phone', 1, 5)");
    raw.execute("INSERT INTO device_tracks (device_id, track_id) SELECT 'd1', id FROM tracks LIMIT 2");
    expect(raw.select('SELECT COUNT(*) c FROM device_tracks').single['c'], greaterThan(0));
    raw.close();
    for (final f in zipIn.files) {
      src.addFile(f.name == 'codecore.sqlite' ? ArchiveFile.bytes(f.name, tmp.readAsBytesSync()) : ArchiveFile.bytes(f.name, f.content as List<int>));
    }
    final zip = File(p.join(dir.path, 'with-devices.zip'))..writeAsBytesSync(ZipEncoder().encode(src));

    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(zip, staging);
    expect(File(p.join(staging.path, 'ready')).existsSync(), isTrue);
    final staged = sqlite.sqlite3.open(p.join(staging.path, 'codecore.sqlite'), mode: sqlite.OpenMode.readOnly);
    addTearDown(staged.close);
    expect(staged.select('SELECT COUNT(*) c FROM device_tracks').single['c'], 0);
    expect(staged.select('SELECT COUNT(*) c FROM device_inventories').single['c'], 0);
    expect(staged.select('SELECT COUNT(*) c FROM tracks').single['c'], greaterThan(0), reason: 'the rest of the library is untouched');
  });

  group('F-316: the copy of the replaced database', () {
    late File dbFile, copy;
    setUp(() {
      dbFile = File(p.join(dir.path, 'codecore.sqlite'));
      copy = File('${dbFile.path}.before-restore')..writeAsStringSync('old');
      File('${copy.path}-wal').writeAsStringSync('wal');
    });

    test('survives two successful starts and goes at the third, with its side files', () {
      expect(countStartForBeforeRestore(dbFile), isFalse);
      expect(countStartForBeforeRestore(dbFile), isFalse);
      expect(copy.existsSync(), isTrue);
      expect(countStartForBeforeRestore(dbFile), isTrue);
      expect(copy.existsSync(), isFalse);
      expect(File('${copy.path}-wal').existsSync(), isFalse);
      expect(File('${copy.path}.starts').existsSync(), isFalse);
    });

    test('no copy: nothing happens and no counter is left', () {
      deleteBeforeRestoreCopy(dbFile);
      expect(countStartForBeforeRestore(dbFile), isFalse);
      expect(File('${copy.path}.starts').existsSync(), isFalse);
    });

    test('the Memoria button deletes it at once', () {
      countStartForBeforeRestore(dbFile);
      deleteBeforeRestoreCopy(dbFile);
      expect(Directory(dir.path).listSync().whereType<File>().map((f) => p.basename(f.path)), isEmpty);
    });
  });

  test('F-133: a big entry is written to disk through a stream, never decoded whole in memory', () async {
    final big = List<int>.generate(6 << 20, (i) => Random(i % 7).nextInt(256));
    final a = Archive()
      ..addFile(ArchiveFile.bytes('manifest.json', '{}'.codeUnits))
      ..addFile(ArchiveFile.bytes('codecore.sqlite', _v28.existsSync() ? ZipDecoder().decodeBytes(_v28.readAsBytesSync()).findFile('codecore.sqlite')!.content as List<int> : []))
      ..addFile(ArchiveFile.bytes('covers/big.bin', big));
    final zip = File(p.join(dir.path, 'big.zip'))..writeAsBytesSync(ZipEncoder().encode(a));
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(zip, staging);
    expect(File(p.join(staging.path, 'covers', 'big.bin')).readAsBytesSync(), big);
    // The whole-entry read is what F-133 removed: it must not come back.
    final src = File('lib/services/backup/restore_service.dart').readAsStringSync();
    expect(src.contains('writeAsBytesSync(f.content'), isFalse);
    expect(src.contains('writeAsBytesSync(db.content'), isFalse);
  });
}
