import 'dart:io';

import 'package:codecore/services/backup/device_startup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('autobk'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<SharedPreferences> run(Map<String, Object> v, {bool identity = true}) async {
    SharedPreferences.setMockInitialValues(v);
    final pr = await SharedPreferences.getInstance();
    if (identity) {
      Directory(p.join(dir.path, 'identity')).createSync();
      File(p.join(dir.path, 'identity', 'cert.pem')).writeAsStringSync('x');
    }
    await applyDeviceStartupRules(pr, dir);
    return pr;
  }

  test('first run (no deviceId): on', () async {
    expect((await run({}, identity: false)).getBool('autoBackup'), isTrue);
  });

  test('existing install, key absent: off, written explicitly', () async {
    final pr = await run({'deviceId': 'a' * 20});
    expect(pr.containsKey('autoBackup'), isTrue);
    expect(pr.getBool('autoBackup'), isFalse);
  });

  test('existing install without identity yet and key absent: still off (an update never turns it on)', () async {
    expect((await run({'deviceId': 'a' * 20}, identity: false)).getBool('autoBackup'), isFalse);
  });

  test('existing prefs without a deviceId (it is created lazily), no files: off', () async {
    final pr = await run({'lastSeenVersion': '1.9.0', 'theme': 'dark'}, identity: false);
    expect(pr.getBool('autoBackup'), isFalse);
  });

  test('empty prefs but the folder holds files: off', () async {
    Directory(p.join(dir.path, 'tag_backups')).createSync();
    File(p.join(dir.path, 'tag_backups', 'a')).writeAsStringSync('x');
    expect((await run({}, identity: false)).getBool('autoBackup'), isFalse);
  });

  test('fresh install: empty folders and the desktop settings file do not count as an install', () async {
    Directory(p.join(dir.path, 'covers')).createSync();
    File(p.join(dir.path, 'settings.json')).writeAsStringSync('{}');
    expect((await run({}, identity: false)).getBool('autoBackup'), isTrue);
  });

  test('a stored value is never changed, whichever it is', () async {
    expect((await run({'deviceId': 'a' * 20, 'autoBackup': true})).getBool('autoBackup'), isTrue);
    expect((await run({'autoBackup': false}, identity: false)).getBool('autoBackup'), isFalse);
  });
}
