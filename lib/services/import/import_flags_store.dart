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

  Future<void> rememberDownloadToo(int id) async =>
      (await _open()).setBool(_downloadTooKey(id), true);

  Future<bool> wantsDownloadToo(int id) async =>
      (await _open()).getBool(_downloadTooKey(id)) ?? false;

  Future<void> forgetDownloadToo(int id) async =>
      (await _open()).remove(_downloadTooKey(id));
}
