import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_log.dart';
import '../../data/settings/pref_keys.dart';

const _kept = {PrefKeys.autoBackup, PrefKeys.backupFolder, PrefKeys.backupLastAt, PrefKeys.downloadLocation};

/// Start-up rules that look at who this device is (F-303), run before anything reads the
/// identity or the settings:
/// - `identity/` is missing but the preferences already carry a `deviceId`: they came from
///   another phone (restore, system backup). Every device-bound key goes (new `deviceId` on
///   next read, no trusted devices, no pairings) except [_kept]: an install that never started
///   sharing looks the same, and must keep its folders and its `autoBackup` choice.
/// - `autoBackup` (D-871): absent on a fresh device → on; absent on an existing install →
///   off, written explicitly so an update never turns it on.
Future<void> applyDeviceStartupRules(SharedPreferences prefs, Directory supportDir) async {
  final fresh = !prefs.containsKey(PrefKeys.deviceId);
  try {
    final identityExists = File(p.join(supportDir.path, 'identity', 'cert.pem')).existsSync();
    if (!fresh && !identityExists) {
      AppLog.w('preferences from another device: new device id, trusted devices and pairings reset');
      for (final k in prefs.getKeys().where((k) => isDeviceBound(k) && !_kept.contains(k)).toList()) {
        await prefs.remove(k);
      }
    }
    if (!prefs.containsKey(PrefKeys.autoBackup)) await prefs.setBool(PrefKeys.autoBackup, fresh);
  } on Object catch (e, st) {
    AppLog.w('device start-up rules failed', e, st);
  }
}
