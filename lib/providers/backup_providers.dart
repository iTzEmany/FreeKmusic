import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../data/settings/key_value_store.dart';

import '../core/app_log.dart';
import '../core/paths.dart';
import '../core/platform.dart';
import '../core/storage_volumes.dart' show kAndroidPrimaryRoot;
import '../services/backup/backup_service.dart';
import '../services/online/download_index.dart';
import 'database_providers.dart';
import 'settings_providers.dart';

/// A backup service over the live database and the app's own folders.
final backupServiceProvider = FutureProvider<BackupService>((ref) async {
  final support = await appSupportDir();
  return BackupService(
    db: ref.watch(databaseProvider),
    prefs: await openSharedPreferences(),
    coversDir: Directory(await coversDir()),
    themeDir: await themeDir(),
    downloadsFile: DownloadIndex.defaultFile(support),
    dislikesFile: File(p.join(support, 'dislikes.json')),
    deviceId: await ref.watch(settingsStoreProvider).deviceId(),
  );
}, retry: (_, _) => null);

/// When the last automatic backup was made (null = never); written by [AutoBackupLast.set].
final backupLastAtProvider = NotifierProvider<AutoBackupLast, DateTime?>(AutoBackupLast.new);

class AutoBackupLast extends Notifier<DateTime?> {
  @override
  DateTime? build() {
    final ms = ref.read(settingsStoreProvider).backupLastAt;
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> set(DateTime d) async {
    await ref.read(settingsStoreProvider).writeBackupLastAt(d.millisecondsSinceEpoch);
    if (ref.mounted) state = d;
  }
}

/// D-883: the default folder of the weekly backup on Android (changeable from the Backup page).
const kAndroidBackupDir = '$kAndroidPrimaryRoot/Music/FreeKmusic/Backup';

/// Android: the folder the user chose, else [kAndroidBackupDir]. With [create] false (just showing it)
/// nothing is made. When the folder cannot be made the answer is '' (nothing is written until the user
/// chooses a folder) and [autoBackupNoFolderProvider] says so.
Future<String> androidBackupFolder({bool create = true, String dir = kAndroidBackupDir, String chosen = ''}) async {
  if (chosen.isNotEmpty) dir = chosen;
  if (!create) return dir;
  try {
    await Directory(dir).create(recursive: true);
    return dir;
  } on FileSystemException catch (e) {
    AppLog.w('backup folder $dir not writable: no backup until the user chooses one', e);
    return '';
  }
}

/// The weekly backup found no folder it can write to: the Backup page asks for one.
final autoBackupNoFolderProvider = NotifierProvider<NoBackupFolder, bool>(NoBackupFolder.new);

class NoBackupFolder extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

/// Where the automatic backups go: the picked folder, else the default on Android.
final backupFolderProvider = FutureProvider<String>((ref) async {
  final chosen = ref.watch(settingsProvider.select((s) => s.backupFolder));
  return isAndroid ? androidBackupFolder(create: false, chosen: chosen) : chosen;
}, retry: (_, _) => null);
