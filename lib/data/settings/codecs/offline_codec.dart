import '../app_settings.dart';
import '../pref_keys.dart';
import 'settings_reader.dart';

/// Offline automatico, resume devices, download folder and automatic backup.
abstract final class OfflineCodec {
  static AppSettings read(SettingsReader r, AppSettings a) => a.copyWith(
    offlineAuto: r.get<bool>(PrefKeys.offlineAuto) ?? false,
    offlineLists: _readOfflineLists(r),
    offlineCapMb: r.get<int>(PrefKeys.offlineCapMb) ?? 2048,
    offlinePlaylists: r.get<List<String>>(PrefKeys.offlinePlaylists) ?? const [],
    resumeDevices: r.get<List<String>>(PrefKeys.resumeDevices) ?? const [],
    offlineBatteryNoticeSeen: r.get<bool>(PrefKeys.offlineBatteryNoticeSeen) ?? false,
    downloadLocation: r.get<String>(PrefKeys.downloadLocation) ?? '',
    autoBackup: r.get<bool>(PrefKeys.autoBackup) ?? false,
    backupFolder: r.get<String>(PrefKeys.backupFolder) ?? '',
  );

  static List<OfflineList> _readOfflineLists(SettingsReader r) {
    final names = r.get<List<String>>(PrefKeys.offlineLists);
    if (names == null) return const AppSettings().offlineLists;
    final all = OfflineList.values.asNameMap();
    for (final n in names.where((n) => !all.containsKey(n))) {
      r.warnOnce('offlineLists.$n', 'offlineLists: unknown list $n dropped');
    }
    return [for (final n in names) ?all[n]];
  }

  static Map<String, Object?> encode(AppSettings s) => {
    PrefKeys.offlineAuto: s.offlineAuto,
    PrefKeys.offlineLists: [for (final l in s.offlineLists) l.name],
    PrefKeys.offlineCapMb: s.offlineCapMb,
    PrefKeys.offlinePlaylists: s.offlinePlaylists,
    PrefKeys.resumeDevices: s.resumeDevices,
    PrefKeys.offlineBatteryNoticeSeen: s.offlineBatteryNoticeSeen,
    PrefKeys.downloadLocation: s.downloadLocation,
    PrefKeys.autoBackup: s.autoBackup,
    PrefKeys.backupFolder: s.backupFolder,
  };
}
