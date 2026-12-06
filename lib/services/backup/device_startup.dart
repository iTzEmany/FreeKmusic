import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_log.dart';
import '../../data/settings/json_file_store.dart';
import '../../data/settings/pref_keys.dart';

const _kept = {PrefKeys.autoBackup, PrefKeys.backupFolder, PrefKeys.backupLastAt, PrefKeys.downloadLocation};

/// Written in the app-support folder (outside the Android system backup, which carries only the database and the
/// preferences): holds the `deviceId` this folder was last started with, empty while none exists yet.
const _markerName = 'device.marker';

/// Files that exist before these rules run (log, settings file of the desktop) or that are the marker itself.
const _startupFiles = ['codecore.log', JsonFileStore.fileName, JsonFileStore.pluginFileName, _markerName];

/// True when the folder holds any file of ours: an empty folder (or empty subfolders created at start) means a
/// fresh install or a phone that got only the database and the preferences.
bool _holdsFiles(Directory dir) {
  if (!dir.existsSync()) return false;
  try {
    for (final e in dir.listSync(recursive: true, followLinks: false)) {
      if (e is! File) continue;
      if (p.equals(e.parent.path, dir.path) && _startupFiles.any(p.basename(e.path).startsWith)) continue;
      return true;
    }
  } on FileSystemException catch (e, st) {
    AppLog.w('support folder not listed, taken as non-empty', e, st);
    return true;
  }
  return false;
}

/// Start-up rules that look at who this device is (F-303), run before anything reads the identity or the settings.
/// A device-local marker `device.marker` holds the `deviceId` of the preferences:
/// - marker equal to the preferences' id (or no id yet): nothing, whatever else exists. The identity is created
///   lazily, so its absence says nothing.
/// - marker absent and the folder holds files: an existing install being updated, marker written, nothing wiped.
/// - marker absent, folder without files, preferences with a `deviceId`: they came from another phone (system
///   backup, restore). Every device-bound key goes (new `deviceId` on next read, no trusted devices, no pairings)
///   except [_kept].
/// - marker holding another id: same as above.
/// After a wipe the marker is empty and the next start, once the new id exists, adopts it (written at the next
/// start rather than at creation: SettingsStore stays unaware of the marker).
/// - `autoBackup` (D-871): absent on a fresh device (no preferences, no files) → on; otherwise → off, written
///   explicitly so an update never turns it on.
Future<void> applyDeviceStartupRules(SharedPreferences prefs, Directory supportDir) async {
  try {
    final marker = File(p.join(supportDir.path, _markerName));
    final id = prefs.getString(PrefKeys.deviceId) ?? '';
    final stored = marker.existsSync() ? marker.readAsStringSync().trim() : null;
    final fresh = prefs.getKeys().isEmpty && !_holdsFiles(supportDir);
    final restored = stored == null ? id.isNotEmpty && !_holdsFiles(supportDir) : stored.isNotEmpty && id.isNotEmpty && stored != id;
    if (restored) {
      AppLog.w('preferences from another device: new device id, trusted devices and pairings reset');
      for (final k in prefs.getKeys().where((k) => isDeviceBound(k) && !_kept.contains(k)).toList()) {
        await prefs.remove(k);
      }
    }
    final now = restored ? '' : id;
    if (stored != now) {
      supportDir.createSync(recursive: true);
      marker.writeAsStringSync(now);
    }
    if (!prefs.containsKey(PrefKeys.autoBackup)) await prefs.setBool(PrefKeys.autoBackup, fresh);
  } on Object catch (e, st) {
    AppLog.w('device start-up rules failed', e, st);
  }
}
