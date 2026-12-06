import 'dart:io';

import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/tag_backup_providers.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:codecore/services/tags/tag_writer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('the backup list follows backups added after it was first read', () async {
    final dir = await Directory.systemTemp.createTemp('tagbak');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/song.mp3')..writeAsStringSync('x');
    final store = TagBackupStore(Directory('${dir.path}/bak'));
    final c = ProviderContainer(
        overrides: [tagBackupStoreProvider.overrideWith((ref) async => store)]);
    addTearDown(c.dispose);
    c.listen(tagBackupsProvider, (_, _) {});

    expect(await c.read(tagBackupsProvider.future), isEmpty);
    await store.add(file.path);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c.read(tagBackupsProvider).value, hasLength(1));
  });

  test('restore goes through the install, never a plain rename (MediaStore refuses it)', () async {
    final dir = await Directory.systemTemp.createTemp('tagbak');
    addTearDown(() => dir.delete(recursive: true));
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
    final dir = await Directory.systemTemp.createTemp('tagbak');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/song.mp3')..writeAsStringSync('original');
    final store = TagBackupStore(Directory('${dir.path}/bak'), install: (from, to) async => File(to).writeAsStringSync('bad'));
    final b = await store.add(file.path);
    await expectLater(store.restore(b), throwsA(isA<TagWriteException>()));
  });

  test('clearAll deletes every backup and the list follows', () async {
    final dir = await Directory.systemTemp.createTemp('tagbak');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/song.mp3')..writeAsStringSync('x');
    final store = TagBackupStore(Directory('${dir.path}/bak'));
    final c = ProviderContainer(overrides: [tagBackupStoreProvider.overrideWith((ref) async => store)]);
    addTearDown(c.dispose);
    c.listen(tagBackupsProvider, (_, _) {});
    await store.add(file.path);
    await store.add(file.path);
    expect(await store.list(), hasLength(2));
    await store.clearAll();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(await store.list(), isEmpty);
    expect(c.read(tagBackupsProvider).value, isEmpty);
    expect(Directory('${dir.path}/bak').listSync(), isEmpty);
  });
}
