import 'dart:io';

import 'package:codecore/providers/backup_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import '../support/temp_dir.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('androidBackupFolder: showing the folder does not create it; a backup does', () async {
    final root = tempDir();
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async => root.path);
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    final dir = p.join(root.path, 'Documents', 'FreeKmusic');
    expect(await androidBackupFolder(create: false, dir: dir), dir);
    expect(Directory(dir).existsSync(), isFalse);
    expect(await androidBackupFolder(dir: dir), dir);
    expect(Directory(dir).existsSync(), isTrue);
  });

  test('androidBackupFolder: the default is Documents/FreeKmusic; an unwritable folder gives \'\'', () async {
    expect(kAndroidBackupDir, endsWith('/Documents/FreeKmusic'));
    expect(await androidBackupFolder(create: false), kAndroidBackupDir);
    final root = tempDir();
    final file = File(p.join(root.path, 'f'))..writeAsStringSync('x');
    expect(await androidBackupFolder(dir: p.join(file.path, 'sub')), '');
  });

  test('desktop: the default folder is under Documents', () async {
    final root = tempDir();
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async => root.path);
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    expect(await desktopDefaultBackupDir(), p.join(root.path, 'FreeKmusic', 'Backup'));
  });
}
