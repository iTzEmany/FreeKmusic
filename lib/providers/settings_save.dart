import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/settings/json_file_store.dart' show desktopSettingsFile;

/// True while the last write of a setting failed (F-1109): the shell warns once per streak, the next change retries.
class SettingsSaveFailedNotifier extends Notifier<bool> {
  @override
  bool build() {
    final f = desktopSettingsFile?.saveFailed; // the desktop file retries by itself and reports here
    if (f != null) {
      void on() => state = f.value;
      f.addListener(on);
      ref.onDispose(() => f.removeListener(on));
      return f.value;
    }
    return false;
  }

  void set(bool failed) => state = failed;
}

final settingsSaveFailedProvider = NotifierProvider<SettingsSaveFailedNotifier, bool>(SettingsSaveFailedNotifier.new);

/// Runs a settings write: a throw or a refused write (`false`) is logged and raises [settingsSaveFailedProvider]; a good one clears it.
Future<void> persistOrWarn(Ref ref, Future<Object?> Function() write, String what) async {
  var failed = false;
  try {
    failed = await write() == false;
    if (failed) AppLog.w('could not save $what: write refused');
  } on Object catch (e, st) {
    failed = true;
    AppLog.w('could not save $what', e, st);
  }
  // On the desktop the file's own saveFailed drives the flag: a good in-memory write must not clear a failing disk.
  if (ref.mounted && desktopSettingsFile == null) ref.read(settingsSaveFailedProvider.notifier).set(failed);
}
