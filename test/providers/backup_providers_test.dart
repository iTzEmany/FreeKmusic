import 'dart:io';

import 'package:codecore/providers/backup_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('androidBackupFolder: showing the folder does not create it; a backup does', () async {
    final root = await Directory.systemTemp.createTemp('bkfolder');
    addTearDown(() => root.delete(recursive: true));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async => root.path);
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    final dir = p.join(root.path, 'Documents', 'FreeKmusic');
    expect(await androidBackupFolder(create: false, dir: dir), dir);
    expect(Directory(dir).existsSync(), isFalse);
    expect(await androidBackupFolder(dir: dir), dir);
    expect(Directory(dir).existsSync(), isTrue);
  });

  test('androidBackupFolder: only Documents/FreeKmusic can be chosen (a SAF path is dropped); an unwritable folder gives \'\'', () async {
    expect(await androidBackupFolder(create: false, chosen: kAndroidDocsBackupDir), kAndroidDocsBackupDir);
    expect(await androidBackupFolder(create: false, chosen: '/storage/emulated/0/Other'), kAndroidBackupDir);
    expect(await androidBackupFolder(create: false), kAndroidBackupDir);
    final root = await Directory.systemTemp.createTemp('bkfolder2');
    addTearDown(() => root.delete(recursive: true));
    final file = File(p.join(root.path, 'f'))..writeAsStringSync('x');
    expect(await androidBackupFolder(dir: p.join(file.path, 'sub')), '');
  });

  test('desktop: the default folder is under Documents', () async {
    final root = await Directory.systemTemp.createTemp('bkdesk');
    addTearDown(() => root.delete(recursive: true));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async => root.path);
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    expect(await desktopDefaultBackupDir(), p.join(root.path, 'FreeKmusic', 'Backup'));
  });
}
