import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/tag_backup_providers.dart';
import 'package:codecore/services/tags/safe_tag_writer.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:codecore/services/tags/tag_writer.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';
import '../support/wait_until.dart';

class _Restorer extends Fake implements SafeTagWriter {
  @override
  Future<FileStamp> restoreBackup(TagBackup b) async => const FileStamp(90, 2000);
}

void main() {
  test('the backup list follows backups added after it was first read', () async {
    final dir = tempDir('tagbak');
    final file = File('${dir.path}/song.mp3')..writeAsStringSync('x');
    final store = TagBackupStore(Directory('${dir.path}/bak'));
    final c = ProviderContainer(
        overrides: [tagBackupStoreProvider.overrideWith((ref) async => store)]);
    addTearDown(c.dispose);
    c.listen(tagBackupsProvider, (_, _) {});

    expect(await c.read(tagBackupsProvider.future), isEmpty);
    await store.add(file.path);
    await waitUntil(() => c.read(tagBackupsProvider).value?.length == 1, reason: 'the list follows the new backup');
    expect(c.read(tagBackupsProvider).value, hasLength(1));
  });

  test('restore goes through the install, never a plain rename (MediaStore refuses it)', () async {
    final dir = tempDir('tagbak');
    final file = File('${dir.path}/song.mp3')..writeAsStringSync('original');
    var installs = 0;
    final store = TagBackupStore(Directory('${dir.path}/bak'), install: (from, to) async {
      installs++;
      File(to).writeAsBytesSync(File(from).readAsBytesSync()); // rewrite in place
      File(from).deleteSync();
    });
    final b = await store.add(file.path);
    file.writeAsStringSync('tagged');
    // The side file must not be in the music folder.
    final stamp = await store.restore(b);
    expect(file.readAsStringSync(), 'original');
    expect(installs, 1);
    expect(stamp.sizeBytes, 8);
    expect(dir.listSync().map((e) => p.basename(e.path)), unorderedEquals(['song.mp3', 'bak']));
  });

  test('restore refuses a result that differs from the backup', () async {
    final dir = tempDir('tagbak');
    final file = File('${dir.path}/song.mp3')..writeAsStringSync('original');
    final store = TagBackupStore(Directory('${dir.path}/bak'), install: (from, to) async => File(to).writeAsStringSync('bad'));
    final b = await store.add(file.path);
    await expectLater(store.restore(b), throwsA(isA<TagWriteException>()));
  });

  test('restoring a backup leaves the song to be measured again', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/a.mp3', title: 't', albumKey: 'k', format: 'mp3', sizeBytes: 100, mtimeMs: 1000, addedAt: 1));
    final traits = TrackTraitsRepository(db);
    await traits.saveMeasure((id: id, path: '/m/a.mp3', sizeBytes: 100, mtimeMs: 1000), bpm: 120, intensity: 1);
    expect(await traits.pendingCount(), 0);
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      safeTagWriterProvider.overrideWith((ref) async => _Restorer()),
    ]);
    addTearDown(c.dispose);
    await c.read(tagBackupOpsProvider).restore(TagBackup(
        id: 'b', path: '/m/a.mp3', sizeBytes: 90, createdAt: DateTime(2026)));
    expect(await traits.pendingCount(), 1);
    final row = await db.select(db.tracks).getSingle();
    expect([row.sizeBytes, row.mtimeMs], [90, 2000]);
  });

  test('clearAll deletes every backup and the list follows', () async {
    final dir = tempDir('tagbak');
    final file = File('${dir.path}/song.mp3')..writeAsStringSync('x');
    final store = TagBackupStore(Directory('${dir.path}/bak'));
    final c = ProviderContainer(overrides: [tagBackupStoreProvider.overrideWith((ref) async => store)]);
    addTearDown(c.dispose);
    c.listen(tagBackupsProvider, (_, _) {});
    await store.add(file.path);
    await store.add(file.path);
    expect(await store.list(), hasLength(2));
    await store.clearAll();
    await waitUntil(() {
      final v = c.read(tagBackupsProvider);
      return v.hasValue && !v.isLoading && v.value!.isEmpty;
    }, reason: 'the list follows clearAll');
    expect(await store.list(), isEmpty);
    expect(c.read(tagBackupsProvider).value, isEmpty);
    expect(Directory('${dir.path}/bak').listSync(), isEmpty);
  });
}
