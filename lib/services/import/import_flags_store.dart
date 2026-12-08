import '../../core/app_log.dart';
import '../../data/settings/key_value_store.dart';
import 'import_options.dart';

/// Per-import device flags kept in the preferences, one key per import.
///
/// «Scarica anche» (D-665): the rows are also downloaded, so a restart does
/// not turn the choice into plain streaming. Removed when the import is cancelled.
class ImportFlagsStore {
  ImportFlagsStore(this._open);

  final Future<KeyValueStore> Function() _open;

  static String _downloadTooKey(int id) => '$importDownloadTooPrefix$id';

  // A failing preferences store must not break start/cancel: log and go on.
  Future<void> rememberDownloadToo(int id) => _guard(
      'remember', id, () async => (await _open()).setBool(_downloadTooKey(id), true));

  Future<bool> wantsDownloadToo(int id) async =>
      (await _open()).getBool(_downloadTooKey(id)) ?? false;

  Future<void> forgetDownloadToo(int id) => _guard(
      'forget', id, () async => (await _open()).remove(_downloadTooKey(id)));

  Future<void> _guard(String what, int id, Future<void> Function() op) async {
    try {
      await op();
    } catch (e, st) {
      AppLog.w('import $id: $what download-too flag failed', e, st);
    }
  }
}
