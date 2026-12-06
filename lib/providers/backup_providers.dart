import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../data/settings/key_value_store.dart';

import '../core/app_log.dart';
import '../core/paths.dart';
import '../core/platform.dart';
import '../core/storage_volumes.dart' show kAndroidPrimaryRoot;
import '../services/backup/backup_service.dart';
import '../services/online/media_publisher.dart' show publishesToMediaStore;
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

/// D-883: the default folder of the weekly backup on Android (written through MediaStore from
/// Android 11) and the only other choice, the folder that works with dart:io.
const kAndroidBackupDir = '$kAndroidPrimaryRoot/Music/FreeKmusic/Backup';
const kAndroidDocsBackupDir = '$kAndroidPrimaryRoot/Documents/FreeKmusic';

/// Android: [kAndroidDocsBackupDir] when it was chosen (or MediaStore refused the default), else
/// [kAndroidBackupDir]: a SAF-picked path of an older version cannot be written, so it is dropped.
/// With [create] false (just showing it) nothing is made, nor with [create] on a MediaStore folder
/// (the zip is handed over, no folder). When the folder cannot be made the answer is '' and
/// [autoBackupNoFolderProvider] says so.
Future<String> androidBackupFolder({bool create = true, String dir = kAndroidBackupDir, String chosen = ''}) async {
  if (chosen == kAndroidDocsBackupDir) dir = chosen;
  if (!create) return dir;
  try {
    await Directory(dir).create(recursive: true);
    return dir;
  } on FileSystemException catch (e) {
    AppLog.w('backup folder $dir not writable: no backup until the user chooses one', e);
    return '';
  }
}

/// Desktop: the folder a new install backs up to when none was picked.
Future<String> desktopDefaultBackupDir() async =>
    p.join((await getApplicationDocumentsDirectory()).path, 'FreeKmusic', 'Backup');

/// Whether the weekly zip goes through MediaStore: Android 11+ and the Music folder (not Documents).
Future<bool> backupViaMediaStore(String chosen) async =>
    isAndroid && chosen != kAndroidDocsBackupDir && await publishesToMediaStore();

/// The weekly backup found no folder it can write to: the Backup page asks for one.
final autoBackupNoFolderProvider = NotifierProvider<NoBackupFolder, bool>(NoBackupFolder.new);

class NoBackupFolder extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

/// Where the automatic backups go: Android, one of the two folders; desktop, the picked folder
/// else the app's default.
final backupFolderProvider = FutureProvider<String>((ref) async {
  final chosen = ref.watch(settingsProvider.select((s) => s.backupFolder));
  if (!isAndroid) return chosen.isNotEmpty ? chosen : desktopDefaultBackupDir();
  return androidBackupFolder(create: false, chosen: chosen);
}, retry: (_, _) => null);
