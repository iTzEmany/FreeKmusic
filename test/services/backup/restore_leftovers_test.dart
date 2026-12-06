import 'dart:io';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:drift/native.dart';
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

  test('a cover name over 255 bytes is skipped, the restore goes on', () async {
    final a = Archive()
      ..addFile(ArchiveFile.bytes('manifest.json', '{}'.codeUnits))
      ..addFile(ArchiveFile.bytes('codecore.sqlite', ZipDecoder().decodeBytes(_v28.readAsBytesSync()).findFile('codecore.sqlite')!.content as List<int>))
      ..addFile(ArchiveFile.bytes('covers/${'x' * 400}.jpg', [1]))
      ..addFile(ArchiveFile.bytes('covers/ok.jpg', [2]));
    final zip = File(p.join(dir.path, 'long.zip'))..writeAsBytesSync(ZipEncoder().encode(a));
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(zip, staging);
    expect(File(p.join(staging.path, 'covers', 'ok.jpg')).existsSync(), isTrue);
    expect(File(p.join(staging.path, 'ready')).existsSync(), isTrue);
  });

  test('a manifest with a wrong-typed backupFormat is «not a backup», not a raw TypeError', () {
    final a = Archive()..addFile(ArchiveFile.bytes('manifest.json', '{"backupFormat":"2"}'.codeUnits));
    final zip = File(p.join(dir.path, 'bad.zip'))..writeAsBytesSync(ZipEncoder().encode(a));
    expect(
      inspectBackup(zip, deviceId: 'd', schemaVersion: kSchemaVersion),
      throwsA(isA<RestoreException>().having((e) => e.reason, 'reason', RestoreReason.notBackup)),
    );
  });

  test('«Unisci» with a corrupt cover entry leaves no partial file and no open handle', () async {
    final good = ZipDecoder().decodeBytes(_v28.readAsBytesSync());
    final a = Archive()..addFile(ArchiveFile.bytes('manifest.json', good.findFile('manifest.json')!.content as List<int>));
    final payload = List<int>.generate(5000, (i) => (i * 7919 + 13) % 251);
    final cover = ArchiveFile.bytes('covers/c.jpg', payload)..compression = CompressionType.none;
    a.addFile(cover);
    final bytes = ZipEncoder().encode(a);
    // Flip bytes of the stored data so the entry fails its CRC / decoding.
    final at = _indexOf(bytes, payload.sublist(0, 100));
    for (var i = 0; i < 100; i++) {
      bytes[at + i] ^= 0xFF;
    }
    final zip = File(p.join(dir.path, 'corrupt.zip'))..writeAsBytesSync(bytes);
    final covers = Directory(p.join(dir.path, 'covers'));
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    try {
      await mergeBackup(zip, db, covers);
    } on Object {
      // either outcome is fine: what matters is what stays on disk
    }
    expect(covers.existsSync() ? covers.listSync().map((e) => p.basename(e.path)).where((n) => n.startsWith('c.jpg')) : const [], isEmpty);
    if (Platform.isLinux) {
      final open = <String>[];
      for (final l in Directory('/proc/self/fd').listSync()) {
        try {
          open.add(Link(l.path).targetSync());
        } on FileSystemException {
          continue; // the descriptor of the listing itself is already gone
        }
      }
      open.removeWhere((t) => !t.contains(covers.path));
      expect(open, isEmpty, reason: 'a handle left open by the failed write');
    }
  });
}

int _indexOf(List<int> hay, List<int> needle) {
  outer:
  for (var i = 0; i <= hay.length - needle.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (hay[i + j] != needle[j]) continue outer;
    }
    return i;
  }
  return -1;
}
