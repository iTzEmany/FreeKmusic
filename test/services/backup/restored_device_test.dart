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

  test('identity present: nothing is touched', () async {
    identity();
    final pr = await prefs(other);
    await applyDeviceStartupRules(pr, dir);
    expect({for (final k in pr.getKeys()) k: pr.get(k)}, other);
  });
}
