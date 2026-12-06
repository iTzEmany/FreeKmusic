import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_info.dart';
import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/backup_queries.dart';
import '../../data/repositories/track_kinds.dart';
import '../../data/settings/pref_keys.dart';
import '../../data/settings/settings_store.dart' show migrateMobileData;
import 'backup_store.dart';

export '../../data/settings/pref_keys.dart' show isDeviceBound, kDeviceBoundKeys, kRetiredSettingKeys;

const kBackupFormat = 1;

const _mobileOldKeys = {PrefKeys.prefetchOnMobile, PrefKeys.enrichOnMetered, PrefKeys.shufflePlusUnmeteredOnly, PrefKeys.releasesUnmeteredOnly};

/// Removes the retired keys (or [keys], for tests) that are present; never touches any other key and never throws on an odd value.
Future<void> pruneRetiredSettings(SharedPreferences prefs, {Set<String>? keys}) async {
  // The six per-track keys stay until `LegacyIdPrefsImport` has copied them into the database (it removes them).
  keys ??= kRetiredSettingKeys.difference(kIdKeyedKeys.toSet());
  // First: the old mobile-data switches feed the new keys before they are removed (D-863); if that failed they stay for the next start.
  final migrated = await migrateMobileData(prefs);
  final gone = <String>[];
  for (final k in keys) {
    if (!migrated && _mobileOldKeys.contains(k)) continue;
    try {
      if (prefs.containsKey(k) && await prefs.remove(k)) gone.add(k);
    } on Object catch (e, st) {
      AppLog.w('retired setting $k not removed', e, st);
    }
  }
  if (gone.isNotEmpty) AppLog.i('pruned ${gone.length} retired settings: ${gone.join(', ')}');
}

class BackupSummary {
  const BackupSummary({
    required this.path,
    required this.bytes,
    required this.tracks,
    required this.playlists,
    required this.covers,
  });

  final String path;
  final int bytes, tracks, playlists, covers;
}

/// `settings.json`: every preference but the device-bound ones, with its type
/// kept (`{"key": {"t": "bool", "v": true}}`).
Map<String, Object?> settingsToJson(SharedPreferences prefs) => {
  for (final k in prefs.getKeys())
    if (!isDeviceBound(k) && !kIdKeyedKeys.contains(k))
      k: switch (prefs.get(k)) {
        final bool v => {'t': 'bool', 'v': v},
        final int v => {'t': 'int', 'v': v},
        final double v => {'t': 'double', 'v': v},
        final String v => {'t': 'string', 'v': v},
        final List<String> v => {'t': 'list', 'v': v},
        _ => null,
      },
}..removeWhere((_, v) => v == null);

/// Writes back what [settingsToJson] wrote; device-bound keys are never set.
Future<void> applySettingsJson(
  SharedPreferences prefs,
  Map<String, dynamic> json,
) async {
  for (final e in json.entries) {
    final v = e.value;
    if (isDeviceBound(e.key) || v is! Map) continue;
    final value = v['v'];
    switch (v['t']) {
      case 'bool' when value is bool:
        await prefs.setBool(e.key, value);
      case 'int' when value is num:
        await prefs.setInt(e.key, value.toInt());
      case 'double' when value is num:
        await prefs.setDouble(e.key, value.toDouble());
      case 'string' when value is String:
        await prefs.setString(e.key, value);
      case 'list' when value is List:
        await prefs.setStringList(e.key, [for (final s in value) '$s']);
    }
  }
  // A backup that carries new mobile-data keys wins over the old ones it also carries; a 1.9.0 one moves only what it carries.
  final newCarried = json.keys.any((k) => k == PrefKeys.mobileData || k.startsWith('${PrefKeys.mobileData}.'));
  await migrateMobileData(prefs, only: newCarried ? <String>{} : {for (final k in json.keys) if (_mobileOldKeys.contains(k)) k});
  await pruneRetiredSettings(prefs);
}

/// Creates `freekmusic-backup-YYYY-MM-DD.zip`: the database (a consistent copy
/// via `VACUUM INTO`), settings, the portable user data, covers and
/// `downloads.json` and `dislikes.json`. The temporary files are ours and always removed.
class BackupService {
  BackupService({
    required this.db,
    required this.prefs,
    required this.coversDir,
    this.themeDir,
    required this.downloadsFile,
    this.dislikesFile,
    required this.deviceId,
    String? platform,
    DateTime Function()? now,
  }) : platform = platform ?? Platform.operatingSystem,
       _now = now ?? DateTime.now;

  final AppDatabase db;
  final SharedPreferences prefs;
  final Directory coversDir;

  /// Pictures of the custom themes; left out of the zip when null or missing.
  final Directory? themeDir;
  final File downloadsFile;

  /// `dislikes.json`; left out of the zip when null or missing.
  final File? dislikesFile;
  final String deviceId, platform;
  final DateTime Function() _now;

  static String fileName(DateTime d) =>
      'freekmusic-backup-${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}.zip';

  Future<BackupSummary> createBackup(
    String outPath, {
    void Function(double)? onProgress,
  }) async {
    final tmp = await Directory.systemTemp.createTemp('codecore-backup');
    try {
      final dbCopy = p.join(tmp.path, 'codecore.sqlite');
      await db.customStatement('VACUUM INTO ?', [dbCopy]);

      final data = await collectUserData(db);
      final trackCount = (await (db.select(
        db.tracks,
      )..where((t) => t.kind.isNotValue(kStreamKind) | t.saved.equals(true))).get()).length;
      final folders = [
        for (final f in await db.select(db.folders).get()) f.path,
      ];
      final manifest = {
        'backupFormat': kBackupFormat,
        'schemaVersion': db.schemaVersion,
        'appVersion': kAppVersion,
        'createdAt': _now().millisecondsSinceEpoch,
        'platform': platform,
        'deviceId': deviceId,
        'folders': folders,
        'trackCount': trackCount,
        'playlistCount': data.playlists.length,
      };
      File(p.join(tmp.path, 'manifest.json'))
          .writeAsStringSync(jsonEncode(manifest));
      File(p.join(tmp.path, 'settings.json'))
          .writeAsStringSync(jsonEncode(settingsToJson(prefs)));
      File(p.join(tmp.path, 'user_data.json'))
          .writeAsStringSync(jsonEncode(data.toJson()));

      final covers = coversDir.existsSync()
          ? [for (final f in coversDir.listSync().whereType<File>()) f.path]
          : <String>[];
      final themeImages = (themeDir?.existsSync() ?? false)
          ? [for (final f in themeDir!.listSync().whereType<File>()) f.path]
          : <String>[];
      final dislikes = (dislikesFile?.existsSync() ?? false)
          ? dislikesFile!.path
          : null;
      final tmpPath = tmp.path;
      await Isolate.run(
        () => _zip(outPath, tmpPath, covers, themeImages, dislikes),
      );
      onProgress?.call(1);
      return BackupSummary(
        path: outPath,
        bytes: File(outPath).lengthSync(),
        tracks: trackCount,
        playlists: data.playlists.length,
        covers: covers.length,
      );
    } finally {
      try {
        await tmp.delete(recursive: true);
      } on FileSystemException catch (e) {
        AppLog.w('backup temp folder not removed', e);
      }
    }
  }
}

/// Time between two automatic backups.
const kBackupEvery = Duration(days: 7);

/// Whether the weekly backup (R-241) is due: never made, or 7 days or more ago.
bool isBackupDue(DateTime? lastAt, DateTime now) => lastAt == null || now.difference(lastAt) >= kBackupEvery;

/// How many automatic backups stay in the folder.
const kBackupsKept = 3;

/// Automatic backups have their own name, so keeping the newest 3 never touches a manual one.
String autoBackupName(DateTime d) => BackupService.fileName(d).replaceFirst('freekmusic-backup-', 'freekmusic-auto-');

final _autoBackupName = RegExp(r'^freekmusic-auto-\d{4}-\d{2}-\d{2}\.zip$');

/// The automatic backups in [names] that rotation deletes: all but the newest [kBackupsKept] - 1
/// (the one just written, [keep], always stays); other files are never touched.
List<String> staleAutoBackups(Iterable<String> names, String keep) =>
    ([
      for (final n in names)
        if (_autoBackupName.hasMatch(n) && n != keep) n,
    ]
          ..sort((a, b) => b.compareTo(a)))
        .skip(kBackupsKept - 1)
        .toList();

/// R-241: when [enabled], a [folder] is chosen and [isBackupDue], writes
/// `freekmusic-auto-<date>.zip` there and keeps the newest [kBackupsKept]
/// (by the date in the name; the zip just written always stays, other files are
/// never touched). The folder is probed (the `.part` file) before the heavy work, and the zip
/// is renamed into place only when complete, so a failure leaves no partial zip and no
/// existing one truncated. Returns whether a backup was made; a failure goes to
/// [onError] (and AppLog) and leaves [saveLastAt] uncalled.
/// With a [store] (Android 11+, D-883) the zip is made in a temp folder and handed to MediaStore;
/// if it refuses the insert, [fallbackFolder] (written with dart:io) is used instead, once logged,
/// and [onFallback] tells the page. [folder] may be empty only with a [store].
Future<bool> runAutoBackupIfDue({
  required BackupService service,
  required bool enabled,
  required String folder,
  required DateTime? lastAt,
  required DateTime now,
  required Future<void> Function(DateTime) saveLastAt,
  required void Function(Object error, StackTrace st) onError,
  BackupStore? store,
  String fallbackFolder = '',
  void Function()? onFallback,
}) async {
  if (!enabled || (folder.isEmpty && store == null) || !isBackupDue(lastAt, now)) return false;
  final name = autoBackupName(now);
  try {
    if (store != null) {
      final tmp = await Directory.systemTemp.createTemp('autobackup');
      try {
        final zip = p.join(tmp.path, name);
        await service.createBackup(zip);
        try {
          await store.publish(zip, name);
          await saveLastAt(now);
          for (final n in staleAutoBackups(await store.list(), name)) {
            await store.delete(n);
          }
          return true;
        } on BackupStoreRefused catch (e, st) {
          AppLog.w('MediaStore refused the backup entry: falling back to $fallbackFolder', e, st);
          if (fallbackFolder.isEmpty) rethrow;
          await Directory(fallbackFolder).create(recursive: true);
          await File(zip).copy(p.join(fallbackFolder, '$name.part'));
          await File(p.join(fallbackFolder, '$name.part')).rename(p.join(fallbackFolder, name));
          onFallback?.call();
          await saveLastAt(now);
          await _rotateFolder(fallbackFolder, name);
          return true;
        }
      } finally {
        await tmp.delete(recursive: true);
      }
    }
    await Directory(folder).create(recursive: true);
    final part = File(p.join(folder, '$name.part'));
    await part.create();
    try {
      await service.createBackup(part.path);
      await part.rename(p.join(folder, name));
    } on Object {
      if (part.existsSync()) await part.delete();
      rethrow;
    }
    await saveLastAt(now);
    await _rotateFolder(folder, name);
    return true;
  } on Object catch (e, st) {
    AppLog.w('automatic backup failed', e, st);
    onError(e, st);
    return false;
  }
}

Future<void> _rotateFolder(String folder, String keep) async {
  final names = [
    await for (final f in Directory(folder).list())
      if (f is File) p.basename(f.path),
  ];
  for (final n in staleAutoBackups(names, keep)) {
    await File(p.join(folder, n)).delete();
  }
}

/// Runs [runAutoBackupIfDue] and, after a failure, nothing more until the next app start
/// (resume and focus would redo the heavy work and fill the Registro).
class AutoBackupRunner {
  bool _failed = false;

  Future<bool> run({
    required BackupService service,
    required bool enabled,
    required String folder,
    required DateTime? lastAt,
    required DateTime now,
    required Future<void> Function(DateTime) saveLastAt,
    required void Function(Object error, StackTrace st) onError,
    BackupStore? store,
    String fallbackFolder = '',
    void Function()? onFallback,
  }) async {
    if (_failed) return false;
    final ok = await runAutoBackupIfDue(
      service: service,
      enabled: enabled,
      folder: folder,
      lastAt: lastAt,
      now: now,
      saveLastAt: saveLastAt,
      store: store,
      fallbackFolder: fallbackFolder,
      onFallback: onFallback,
      onError: (e, st) {
        _failed = true;
        onError(e, st);
      },
    );
    return ok;
  }

  /// A failure outside the run (the service could not be built): also blocks retries.
  void fail() => _failed = true;
  bool get failed => _failed;
}

const _alreadyCompressed = {'.jpg', '.jpeg', '.png', '.webp'};

void _zip(
  String outPath,
  String tmp,
  List<String> covers,
  List<String> themeImages,
  String? dislikes,
) {
  final enc = ZipFileEncoder()..create(outPath);
  for (final name in ['manifest.json', 'settings.json', 'user_data.json']) {
    enc.addFileSync(File(p.join(tmp, name)), name);
  }
  enc.addFileSync(File(p.join(tmp, 'codecore.sqlite')), 'codecore.sqlite');
  if (dislikes != null) enc.addFileSync(File(dislikes), 'dislikes.json');
  for (final c in covers) {
    final level = _alreadyCompressed.contains(p.extension(c).toLowerCase())
        ? ZipFileEncoder.store
        : ZipFileEncoder.gzip;
    enc.addFileSync(File(c), 'covers/${p.basename(c)}', level);
  }
  for (final t in themeImages) {
    enc.addFileSync(File(t), 'theme/${p.basename(t)}', ZipFileEncoder.store);
  }
  enc.closeSync();
}
