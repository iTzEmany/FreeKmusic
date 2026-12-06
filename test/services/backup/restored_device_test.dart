import 'dart:io';

import 'package:codecore/services/backup/device_startup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('devstart'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<SharedPreferences> prefs(Map<String, Object> v) async {
    SharedPreferences.setMockInitialValues(v);
    return SharedPreferences.getInstance();
  }

  void identity() {
    Directory(p.join(dir.path, 'identity')).createSync();
    File(p.join(dir.path, 'identity', 'cert.pem')).writeAsStringSync('x');
  }

  const other = {
    'deviceId': 'aaaaaaaaaaaaaaaaaaaa',
    'trustedDevices': '[{"id":"x"}]',
    'jamFriends': 'f',
    'importDownloadToo.1': true,
    'theme': 'dark',
    'downloadLocation': '/music',
    'autoBackup': false,
  };

  test('preferences with a deviceId but no identity: another phone, device-bound keys cleaned', () async {
    final pr = await prefs(other);
    await applyDeviceStartupRules(pr, dir);
    for (final k in ['deviceId', 'trustedDevices', 'jamFriends', 'importDownloadToo.1']) {
      expect(pr.containsKey(k), isFalse, reason: k);
    }
    expect(pr.getString('theme'), 'dark');
    expect(pr.getString('downloadLocation'), '/music');
    expect(pr.getBool('autoBackup'), isFalse);
  });

  test('the wipe keeps backupFolder, backupLastAt, downloadLocation and autoBackup', () async {
    final pr = await prefs({...other, 'backupFolder': '/b', 'backupLastAt': 5});
    await applyDeviceStartupRules(pr, dir);
    expect(pr.getString('backupFolder'), '/b');
    expect(pr.getInt('backupLastAt'), 5);
    expect(pr.getString('downloadLocation'), '/music');
    expect(pr.getBool('autoBackup'), isFalse);
  });

  test('an install that never shared (deviceId, no identity, but files): nothing wiped, at every start', () async {
    Directory(p.join(dir.path, 'tag_backups')).createSync();
    File(p.join(dir.path, 'tag_backups', 'a')).writeAsStringSync('x');
    final pr = await prefs(other);
    for (var i = 0; i < 3; i++) {
      await applyDeviceStartupRules(pr, dir);
      expect({for (final k in pr.getKeys()) k: pr.get(k)}, other);
    }
    expect(File(p.join(dir.path, 'device.marker')).readAsStringSync(), 'aaaaaaaaaaaaaaaaaaaa');
  });

  test('restored phone wiped once; the new id adopted at the next start, nothing more is wiped', () async {
    final pr = await prefs(other);
    await applyDeviceStartupRules(pr, dir);
    expect(pr.containsKey('deviceId'), isFalse);
    await pr.setString('deviceId', 'b' * 16); // created lazily
    await pr.setString('trustedDevices', 't'); // paired meanwhile
    Directory(p.join(dir.path, 'identity')).createSync();
    for (var i = 0; i < 2; i++) {
      await applyDeviceStartupRules(pr, dir);
      expect(pr.getString('deviceId'), 'b' * 16);
      expect(pr.getString('trustedDevices'), 't');
    }
    expect(File(p.join(dir.path, 'device.marker')).readAsStringSync(), 'b' * 16);
  });

  test('marker with another deviceId: restored, wiped', () async {
    File(p.join(dir.path, 'device.marker')).writeAsStringSync('z' * 16);
    File(p.join(dir.path, 'f')).writeAsStringSync('x');
    final pr = await prefs(other);
    await applyDeviceStartupRules(pr, dir);
    expect(pr.containsKey('trustedDevices'), isFalse);
    expect(pr.getString('theme'), 'dark');
  });

  test('identity present: nothing is touched', () async {
    identity();
    final pr = await prefs(other);
    await applyDeviceStartupRules(pr, dir);
    expect({for (final k in pr.getKeys()) k: pr.get(k)}, other);
  });
}
